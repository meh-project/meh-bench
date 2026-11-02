require 'digest'
require 'fileutils'
require 'open3'
base='/tmp/meh-arm64-resume-20261020/bloat-review'
source=base+'/verbose-runtime-oracle'
root='/Users/orb/src/meh'
report=root+'/bench/selfhost/results/test-consolidation-2026-10-20'
evidence=base+'/verbose-runtime-oracle-evidence'
raise 'gate missing or archive exists' unless File.file?(source+'/DONE')&&!File.exist?(evidence)
FileUtils.mkdir_p(evidence)
FileUtils.cp_r(source,evidence+'/verification')
FileUtils.cp(base+'/verify-verbose-runtime-oracle.sh',evidence)
FileUtils.cp(__FILE__,evidence)
FileUtils.cp(base+'/zero-branches/wider-v2/checks/branch-family.log',evidence+'/original-wider-failure.log')
%w[07_values_calls.sh 06_maps_floats.sh].each{|n|FileUtils.cp(root+'/bench/darwin-arm64/runner/checks/'+n,evidence)}
FileUtils.cp_r(root+'/bench/darwin-arm64/constant_branches',evidence)
original,err,status=Open3.capture3('git','-C',root,'show','HEAD:bench/darwin-arm64/runner/checks/07_values_calls.sh')
raise err unless status.success?
File.write(evidence+'/original-values-calls.sh',original)
files=Dir.glob(evidence+'/**/*').select{|p|File.file?(p)}.sort
File.write(evidence+'/SHA256SUMS',files.map{|p|"#{Digest::SHA256.file(p).hexdigest}  #{p.delete_prefix(evidence+'/')}\n"}.join)
raise 'tar failed' unless system('tar','-czf',report+'/verbose-runtime-evidence.tar.gz','-C',evidence,'.')
check=base+'/verbose-runtime-oracle-archive-check'
FileUtils.mkdir_p(check)
raise 'extract failed' unless system('tar','-xzf',report+'/verbose-runtime-evidence.tar.gz','-C',check)
Dir.chdir(check){raise 'manifest failed' unless system('shasum','-a','256','-c','SHA256SUMS',out:base+'/verbose-runtime-oracle-archive-verification.log')}
%w[check.log controls.tsv].each{|n|FileUtils.cp(source+'/'+n,report+'/verbose-runtime-'+n)}
puts "Verified #{files.size} verbose runtime evidence files"
