require 'csv'
require 'fileutils'
require 'digest'
require 'open3'
work=File.dirname(__FILE__)
repo='/Users/orb/src/meh'
out="#{repo}/bench/gzip/results/insert-range-2026-10-18"
FileUtils.mkdir_p(out)
%w[pilot-samples.tsv pilot-summary.tsv confirmed-samples.tsv confirmed-summary.tsv paired-summary.tsv control-samples.tsv control-summary.tsv control-paired-summary.tsv program-identities.tsv tiny-samples.tsv tiny-summary.tsv tiny-paired-summary.tsv tiny-control-samples.tsv tiny-control-summary.tsv tiny-control-paired-summary.tsv].each { |p| FileUtils.cp("#{work}/#{p}","#{out}/#{p}") }
%w[comparison-samples.tsv comparison-summary.tsv].each { |p| FileUtils.cp("#{work}/comparison/#{p}","#{out}/#{p}") }
paired=CSV.read("#{out}/paired-summary.tsv",headers:true,col_sep:"\t")
comparison=CSV.read("#{out}/comparison-summary.tsv",headers:true,col_sep:"\t").group_by { |r| File.basename(r['input']) }
labels={'mixed.input'=>'Mixed, 8 MB','random.input'=>'Random, 8 MB','source.input'=>'Compiler source, 1.26 MB','text.input'=>'Repeated paragraph, 8 MB','periodic-1.input'=>'Repeating A, 8 MB','periodic-3.input'=>'Repeating ABC, 8 MB','periodic-5.input'=>'Repeating ABCDE, 8 MB','periodic-7.input'=>'Repeating ABCDEFG, 8 MB'}
text=<<~MD
# Insert accepted match interiors in one bounded loop

This phase changes Meh's DEFLATE code directly. The compiler is unchanged from
`1b7290e9`: the verified third-generation native compiler has SHA-256
`6776fa11db8e33a5e05f6e7110850ac35553182cbd7558b8c0afa9e20196267a`.
Both executables use that compiler, `-O2`, NEON, the checkout stdlib, full
static runtime/stdlib and the same cache path. The complete baseline source
manifest matches the preceding compiler-inlining cohort. Both programmes
are freshly built for this paired comparison.

A normal optimised-code profile of repeated-text compression locates 962 of
2,477 samples (38.8%) in insertion calls from the accepted-match interior loop.
The profiler initially could not inspect the process in the sandbox; the
successful run uses the same programme outside it. Addresses are mapped with
an unstripped build whose entire instruction section matches the sampled
stripped executable. `--profile-symbols` is deliberately avoided because it
disables automatic inlining.

The new range helper hoists the eight-byte-read boundary out of the interior
loop. It keeps both hash calculations and every table update in the original
position order, including the previous long-hash candidate. At most seven
positions at the block tail use the existing single-position helper. The
matcher selects the same candidates and emits the same tokens and bytes.
Single-position insertion sites, compression policy, buffers and table layouts
are unchanged. No compiler directive or scheduler change is involved.

## Paired measurements

Apple M1 Max, macOS 26.7.1. An initial 15-pair pilot is followed by 75 alternating
pairs on all 22 existing inputs, with two warmups per variant and input in
each cohort. Timers surround the ordinary compression API, excluding file
reads/writes. Every sample is retained. Every execution checks compressed
hashes; system gzip independently decodes the first warmup for each
variant/input to the exact original bytes. Source, compiler, executable and input guards pass at
both ends of each cohort. No builds or profiling overlap timings.

| Input | Baseline ms | Range insertion ms | Runtime reduction |
| --- | ---: | ---: | ---: |
MD
labels.each do |name,label|
 r=paired.find { |v| File.basename(v['input'])==name }; abort "missing #{name}" unless r
 text << "| #{label} | #{format('%.3f',r['baseline_ns'].to_f/1e6)} | #{format('%.3f',r['candidate_ns'].to_f/1e6)} | #{format('%.2f',-r['median_change_percent'].to_f)}% |\n"
end
significant=paired.count { |r| r['paired_high95_percent'].to_f<0 }
rss_changes=paired.map { |r| r['candidate_rss'].to_i-r['baseline_rss'].to_i }.uniq.sort
text << <<~MD

#{significant} of 22 paired-median bootstrap 95% intervals lie entirely below zero.
Intervals use 10,000 paired resamples and fixed seed 20261018. The raw tables
retain all medians, p95 values, peak process RSS, output sizes and pair counts.
Median process RSS is one 16 KiB page lower on all 22 inputs in this cohort;
codec buffers and allocations are unchanged. Instruction sections grow from
207,760 to 208,408 bytes: 648 bytes (0.31%). Executable sizes are 272,544 and
272,560 bytes.

Seventy-five same-file control pairs on random input, `xargs.1` and periodic
ABC use the exact candidate executable under both labels. Their full paired
intervals and raw samples are retained separately; tiny changes outside the
main matched-data gains should be judged against those controls. All three
control intervals span zero.

The 75-pair `xargs.1` result is **0.98% slower**, despite the pilot's 0.33%
improvement. A further **375 pairs** give 2.698 versus 2.692 ms, a 0.22%
median reduction; the paired interval is -0.2964% to 0.0000%, with 203 of 375
pairs faster. A matching 375-pair same-file control has a +0.07% median
change and interval -0.2241% to +0.5307%. The longer check does not reproduce
the initial slowdown. All cohorts remain published, and no speed gain is
claimed for `xargs.1` or random input.

## Fresh competition

Fifteen rotating three-way repeats and two warmups per implementation/input
compare the current candidate with the existing pinned Go 1.27.2 default-gzip
and system zlib 1.2.12 level-6 fixtures. Medians below are a separate cohort
from the paired measurements. At 15 repeats, nearest-rank p95 is the maximum;
all tail observations remain in the raw tables.

| Input | Meh ms | zlib ms | Go ms |
| --- | ---: | ---: | ---: |
MD
%w[mixed.input random.input source.input text.input periodic-3.input].each do |name|
 rows=comparison.fetch(name)
 values=%w[meh zlib go].map { |variant| rows.find { |r| r['variant']==variant }.fetch('median_ns').to_f/1e6 }
 text << "| #{labels.fetch(name)} | #{values.map { |v| format('%.3f',v) }.join(' | ')} |\n"
end
abort 'Go ranking changed' unless comparison.all? { |_,r| r.find { |v| v['variant']=='go' }['median_ns'].to_i < r.find { |v| v['variant']=='meh' }['median_ns'].to_i }
wins=comparison.count { |_,r| r.find { |v| v['variant']=='meh' }['median_ns'].to_i < r.find { |v| v['variant']=='zlib' }['median_ns'].to_i }
text << <<~MD

Meh beats zlib on #{wins} of 22 inputs; Go remains faster on all 22. Compression
sizes remain identical to the preceding Meh compiler-only phase. All three
implementations decode to the same input; their compressed streams differ.
The C++ fixture preallocates output before timing, whereas Meh/Go use their
ordinary allocating APIs. Process RSS includes runtime and preloaded buffers.

## Verification and evidence

The new permanent regression compares every entry in both production hash
tables with an independent byte-at-a-time reference over **3,072 ranges** on
each of native ARM64 and LLVM. Inputs include zeroes, period-three bytes,
random and low-alphabet data, empty ranges, unaligned starts, every short
read boundary and longer match interiors. Inaccessible pages immediately
follow each input; stale tables persist across ranges to expose collision
ordering. Both backends report zero leaks. The regression is now part of the
existing gzip differential check.

The full gzip differential suite passes with native and LLVM, including
length-258 encoding, malformed/truncated streams, secondary Huffman tables,
4,436 sampler cases and 10,341 guarded matcher cases per implementation.
The final streaming/tar and system gzip interoperability checks pass as well.

`evidence.tar.gz` contains build and verification logs, the mapped normal-code
profile and mapping proof, drivers, source snapshots/patch, complete input and
source guards, executable identities, reference fixture source/version records
and section-size output. Binaries, caches and copied standard libraries are
omitted. `SHA256SUMS` covers the complete published record.
MD
File.write("#{out}/README.md",text)
stage="#{work}/evidence"
FileUtils.mkdir_p(stage)
copy=lambda do |source,target|
 FileUtils.mkdir_p(File.dirname(target)); FileUtils.cp(source,target)
end
Dir.glob("#{work}/*").select { |p| File.file?(p) && File.basename(p) != 'publication.log' && p.match?(/\.(log|sh|rb|meh|txt|tsv|sha256|stdout|stderr)$/) }.each { |p| copy.call(p,"#{stage}/#{File.basename(p)}") }
Dir.glob("#{work}/comparison/*").select { |p| File.file?(p) && p.match?(/\.(log|rb|txt|tsv)$/) }.each { |p| copy.call(p,"#{stage}/comparison/#{File.basename(p)}") }
%w[stdlib/deflate/tokens.meh tests/gzip/match_insert.meh tests/gzip/match_insert_test.sh tests/gzip/guard.c tests/gzip/gzip_differential_test.sh scripts/selfhost-lib.sh scripts/normalise-macho.pl].each { |p| copy.call("#{repo}/#{p}","#{stage}/source/#{p}") }
reference='/tmp/meh-gzip-competition-20261018/evidence'
%w[compress.cpp compress.go compress.meh versions.txt zlib-version.txt fixtures.sha256 programs.sha256 build.sh commands.txt].each { |p| copy.call("#{reference}/#{p}","#{stage}/reference/#{p}") }
patch,err,status=Open3.capture3('git','diff','HEAD','--','stdlib/deflate/tokens.meh','tests/gzip/gzip_differential_test.sh',chdir:repo); abort err unless status.success?
File.write("#{stage}/source/tracked-changes.patch",patch)
_,err,status=Open3.capture3('tar','-czf',"#{out}/evidence.tar.gz",'-C',stage,'.'); abort err unless status.success?
File.write("#{out}/SHA256SUMS",Dir.children(out).reject { |p| p=='SHA256SUMS' }.sort.map { |p| "#{Digest::SHA256.file("#{out}/#{p}").hexdigest}  #{p}\n" }.join)
puts text
