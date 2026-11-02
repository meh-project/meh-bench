require 'fileutils'
require 'digest'
base = '/tmp/meh-arm64-resume-20261019/llvm-memory-probe'
stage = base + '/evidence'
raise 'ten-worker comparison incomplete' unless File.file?(base + '/TEN-WORKERS-DONE')
raise 'four-worker profile incomplete' unless File.file?(base + '/four-workers/DONE')
raise 'classified summaries absent' unless File.file?(base + '/classified-component-summary.tsv')
raise 'archive exists' if File.exist?(stage)
patterns = [
 '*.{sh,awk,rb,md,sha256,tsv}', '*DONE', '*check', '*-test.log',
 'compare-ten-workers.log', 'four-workers.log',
 'ten-workers-{before,after}/*', 'four-workers/*',
 'ten-workers-{before,after}/observer-test/*', 'four-workers/observer-test/*'
]
files = patterns.flat_map { |p| Dir.glob(base + '/' + p) }.select do |p|
 File.file?(p) && !%w[mehc builder draft-identities.sha256].include?(File.basename(p))
end.uniq.sort
files.each do |source|
 raise "unexpected binary: #{source}" if File.binread(source,4096).to_s.include?("\0")
 target = stage + '/' + source.delete_prefix(base + '/')
 FileUtils.mkdir_p(File.dirname(target))
 FileUtils.cp(source,target)
end
FileUtils.mkdir_p(stage + '/source-snapshots')
%w[selfhost-lib.sh normalise-macho.pl].each do |name|
 FileUtils.cp('/Users/orb/src/meh/scripts/' + name, stage + '/source-snapshots/' + name)
end
FileUtils.cp('/Users/orb/src/meh/bench/selfhost/phase-summary.awk', stage + '/source-snapshots/phase-summary.awk')
File.write(stage + '/ARCHIVE-NOTES', <<~NOTE)
Serial full LLVM build process-tree diagnostics at frozen main 49fa3e46.
Ten-worker predecessor/candidate builds pass normalised output identity and
source/tool/output smoke guards. A separate four-worker candidate observation
uses the existing flag; no default changes are proposed. Raw sampled process
RSS is not unique physical RAM or live heap. Original rows retain macOS
parenthesised comm forms; post-processing recognises exact (llc)/(opt) aliases
and verifies unchanged compiler/tree RSS and child counts. Sampling can miss
brief peaks. Rusage/compiler peaks are recorded independently. No whole-build
speedup claim comes from these ordered single diagnostic observations.
Binaries/caches/generated IR are omitted; hashes, sizes, policies, tool/source
identities and raw resource/process measurements are retained. Self-host
normalisation source is included; it removes signatures/UUIDs only.
NOTE
manifest = Dir.glob(stage + '/**/*').select { |p| File.file?(p) }.sort
File.write(stage + '/SHA256SUMS', manifest.map { |p| Digest::SHA256.file(p).hexdigest + '  ' + p.delete_prefix(stage + '/') }.join("\n") + "\n")
File.write(base + '/archive-files.txt', (manifest.map { |p| p.delete_prefix(stage + '/') } + ['SHA256SUMS']).join("\n") + "\n")
raise 'tar failed' unless system('tar','-czf',base + '/evidence.tar.gz','-C',stage,'.')
puts "Archived #{manifest.length} files"
