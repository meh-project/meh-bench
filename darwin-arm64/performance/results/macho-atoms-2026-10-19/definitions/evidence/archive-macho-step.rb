require 'fileutils'
require 'digest'
require 'csv'
work = '/tmp/meh-arm64-resume-20261019'
root = '/Users/orb/src/meh'
report = root + '/bench/darwin-arm64/performance/results/macho-atoms-2026-10-19'
stage = work + '/macho-archive'
raise 'archive already exists' if File.exist?(stage) || File.exist?(report)
raise 'incomplete validation' unless File.file?(work + '/macho-step-v2/VALIDATED') && File.file?(work + '/macho-assembly-measurements/DONE')
FileUtils.mkdir_p(stage)
FileUtils.mkdir_p(report)
patterns = [
 'capture-link.sh', 'compare-macho-compiler.rb', 'probe-macho-boundaries.sh', 'measure-macho-assembly.sh', 'archive-macho-step.rb',
 'compiler-size-probe/baseline/{main.s,build.log,link-arguments.*,link.map,objects.tsv,objects/*}',
 'compiler-size-probe/comparison-v2/{DONE,summary.tsv}',
 'compiler-size-probe/comparison-v2/{baseline,both,temporary-branches}/{sections.txt,function-starts.txt,link.map,check.log,strip.log,assemble.log,link.log}',
 'macho-step-v2/{*.sh,*.sha256,*.patch,revision,VALIDATED,validation-*,selfhost.log,build.log}',
 'macho-step-v2/selfhost/{timings.log,first.log,second.log,third.log}',
 'macho-step-v2/checks/*', 'macho-step-v2/helper-controls/*.{log,stdout,stderr}',
 'macho-assembly-measurements/*'
]
files = patterns.flat_map { |p| Dir.glob(work + '/' + p) }.select { |p| File.file?(p) }.uniq.sort
files.each do |path|
 target = stage + '/' + path.delete_prefix(work + '/')
 FileUtils.mkdir_p(File.dirname(target))
 FileUtils.cp(path, target)
end
Dir.chdir(root) do
 patch = IO.popen(['git','diff','HEAD','--','mehc','tests/toolchain'], &:read)
 File.write(stage + '/final-source.patch', patch)
 ['tests/toolchain/darwin_arm64_dead_strip_test.sh', 'tests/toolchain/direct_tsan_test.sh'].each do |path|
  target = stage + '/final-tests/' + path
  FileUtils.mkdir_p(File.dirname(target))
  FileUtils.cp(path, target)
 end
end
bins = ['macho-step/stage1','macho-step-v2/predecessor','macho-step-v2/bin/mehc','macho-step-v2/selfhost/first','macho-step-v2/selfhost/second','macho-step-v2/selfhost/third','compiler-size-probe/baseline/mehc','compiler-size-probe/comparison-v2/both/mehc','compiler-size-probe/comparison-v2/both/mehc-stripped']
File.write(stage + '/binary-identities.tsv', "file\tbytes\tsha256\n" + bins.map { |p| [p, File.size(work+'/'+p), Digest::SHA256.file(work+'/'+p).hexdigest].join("\t") }.join("\n") + "\n")
manifest = Dir.glob(stage + '/**/*').select { |p| File.file?(p) }.sort
File.write(stage+'/SHA256SUMS', manifest.map { |p| Digest::SHA256.file(p).hexdigest + '  ' + p.delete_prefix(stage+'/') }.join("\n") + "\n")
File.write(report+'/archive-files.txt', (manifest.map { |p| p.delete_prefix(stage+'/') } + ['SHA256SUMS']).join("\n") + "\n")
raise 'tar failed' unless system('tar','-czf',report+'/evidence.tar.gz','-C',stage,'.')
FileUtils.cp(work+'/macho-assembly-measurements/samples.tsv',report+'/assembler-samples.tsv')
FileUtils.cp(work+'/compiler-size-probe/comparison-v2/summary.tsv',report+'/binary-sizes.tsv')
puts report
