require 'fileutils'; require 'digest'; require 'csv'; require 'open3'
work=File.dirname(__FILE__)
out='/Users/orb/src/meh/bench/gzip/results/match-bases-2026-10-18'
%w[pilot-samples.tsv pilot-summary.tsv confirmed-samples.tsv confirmed-summary.tsv].each { |p| FileUtils.cp("#{work}/#{p}","#{out}/#{p}") if File.file?("#{work}/#{p}") }
text=<<~MD
# Skip unconditional matcher address hoisting

Not retained, following the user's request to skip modest large-input gains
with smaller-input losses. The public stdlib matchers are restored exactly.
The next investigation should use a cheap match-level signal rather than
applying address hoisting unconditionally or classifying whole files.

Both variants use the verified native compiler SHA-256
`6776fa11db8e33a5e05f6e7110850ac35553182cbd7558b8c0afa9e20196267a`,
NEON, `-O2`, full static runtime/stdlib and the same cache path. Baseline code
is `c9e80e41`. The candidate computes current/candidate pointer bases once
before its 64-bit comparison loops and removes a redundant overlapping-input
byte-tail branch. No data buffers or compression choices change.

Fifteen alternating pairs and two warmups per variant/input cover all 22
existing fixtures. Every compressed hash matches baseline; system gzip decodes
the first warmup for each variant/input exactly. The pilot's source/input/
executable guards pass. Native and LLVM each pass the existing 10,341-case
regression for both actual production matcher functions, including guard-page
tails, overlapping distances and every full-match mismatch position.

| Input | Baseline ms | Hoisted ms | Time change |
| --- | ---: | ---: | ---: |
MD
rows=CSV.read("#{work}/pilot-summary.tsv",headers:true,col_sep:"\t").group_by { |r| File.basename(r['input']) }
%w[mixed.input source.input text.input asyoulik.txt fields.c xargs.1 periodic-3.input].each do |input|
 a,b=rows.fetch(input); x=a['median_ns'].to_f; y=b['median_ns'].to_f
 text << "| #{input} | #{format('%.3f',x/1e6)} | #{format('%.3f',y/1e6)} | #{format('%+.2f',(y/x-1)*100)}% |\n"
end
count=CSV.read("#{work}/confirmed-samples.tsv",headers:true,col_sep:"\t").length
text << <<~MD

These are pilot observations, not confirmed regression estimates. A further
75-repeat comparison included a byte-tail-only variant, whose native/LLVM
bounds checks also pass. That comparison was explicitly stopped at the user's
request after #{count} timed observations. Its partial raw tables are preserved;
no complete-cohort, tail-only speed, bootstrap or final source-guard claim is
made for that interrupted run. The process exited with status 130 before the
baseline source was restored. No samples are silently discarded.

The record retains the 660 timed pilot observations, 88 pilot warmups, partial
follow-up rows, exact source variants, drivers, build/check logs and program/
source identities. Binaries and caches are omitted from the evidence archive.
No compiler, stdlib or test source change is retained. Future retained changes
with a confirmed regression must still beat Go or zlib on that same input.
MD
File.write("#{out}/README.md",text)
stage="#{work}/evidence"; FileUtils.mkdir_p(stage)
Dir.glob("#{work}/*").select { |p| File.file?(p) && File.basename(p)!='publication.log' && p.match?(/\.(meh|rb|sh|log|tsv|sha256)$/) }.each { |p| FileUtils.cp(p,"#{stage}/#{File.basename(p)}") }
_,err,status=Open3.capture3('tar','-czf',"#{out}/evidence.tar.gz",'-C',stage,'.'); abort err unless status.success?
File.write("#{out}/SHA256SUMS",Dir.children(out).reject { |p| p=='SHA256SUMS' }.sort.map { |p| "#{Digest::SHA256.file("#{out}/#{p}").hexdigest}  #{p}\n" }.join)
