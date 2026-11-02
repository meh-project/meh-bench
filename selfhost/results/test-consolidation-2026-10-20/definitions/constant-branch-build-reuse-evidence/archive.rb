require 'digest'
require 'fileutils'
require 'open3'
root='/Users/orb/src/meh'
base='/tmp/meh-arm64-resume-20261020/bloat-review/constant-branch-test-consolidation'
report=root+'/bench/selfhost/results/test-consolidation-2026-10-20'
evidence=base+'/evidence'
raise 'missing completed validation or evidence exists' unless File.file?(base+'/validation/DONE')&&!File.exist?(evidence)
old,err,status=Open3.capture3('tar','-xOf',report+'/verbose-runtime-evidence.tar.gz','./07_values_calls.sh')
raise err unless status.success?
helper=lambda do |source|
 first=source.index('verbose_direct_programme_tools() {')
 raise 'missing parser' unless first
 last=source.index("\n}\n",first)
 raise 'missing parser end' unless last
 source[first..last+2]
end
previous=helper.call(old)
current=helper.call(File.read(root+'/bench/darwin-arm64/runner/checks/07_values_calls.sh'))
raise 'verbose parser changed' unless previous==current
FileUtils.mkdir_p(evidence)
FileUtils.cp_r(base+'/validation',evidence)
%w[prepare.rb validate.sh inventory.txt].each{|n|FileUtils.cp(base+'/'+n,evidence)}
FileUtils.cp(__FILE__,evidence)
File.write(evidence+'/unchanged-verbose-parser.sh',current+"\n")
File.write(evidence+'/parser-reuse-proof.txt',"The current verbose_direct_programme_tools body exactly matches the body retained with the six earlier real-log controls. No controls were re-executed or relabelled.\nBody SHA256: #{Digest::SHA256.hexdigest(current)}\nPrior archive SHA256: #{Digest::SHA256.file(report+'/verbose-runtime-evidence.tar.gz').hexdigest}\n")
%w[03_ownership_strings.sh 06_maps_floats.sh].each{|n|FileUtils.cp(root+'/bench/darwin-arm64/runner/checks/'+n,evidence)}
FileUtils.cp(report+'/verbose-runtime-controls.tsv',evidence)
files=Dir.glob(evidence+'/**/*').select{|p|File.file?(p)}.sort
File.write(evidence+'/SHA256SUMS',files.map{|p|"#{Digest::SHA256.file(p).hexdigest}  #{p.delete_prefix(evidence+'/')}\n"}.join)
archive=report+'/constant-branch-build-reuse-evidence.tar.gz'
raise 'archive exists' if File.exist?(archive)
raise 'archive failed' unless system('tar','-czf',archive,'-C',evidence,'.')
check=base+'/archive-check'
raise 'extraction exists' if File.exist?(check)
FileUtils.mkdir_p(check)
raise 'extract failed' unless system('tar','-xzf',archive,'-C',check)
Dir.chdir(check){raise 'archive checksum failure' unless system('shasum','-a','256','-c','SHA256SUMS',out:base+'/archive-verification.log')}
FileUtils.cp(base+'/inventory.txt',report+'/constant-branch-test-inventory.txt')
FileUtils.cp(base+'/validation/build-calls.log',report+'/constant-branch-build-calls.log')
File.write(report+'/constant-branch-verification.log',File.read(base+'/validation/check.log')+File.read(base+'/validation/invocation-check')+File.read(evidence+'/parser-reuse-proof.txt'))
puts "Archived #{files.size} files; extracted checksums and exact unchanged parser body pass"
