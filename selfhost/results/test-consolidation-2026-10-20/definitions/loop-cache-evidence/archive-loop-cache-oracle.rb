require 'digest'
require 'fileutils'
require 'open3'
base='/tmp/meh-arm64-resume-20261020/bloat-review'
root='/Users/orb/src/meh'
report=root+'/bench/selfhost/results/test-consolidation-2026-10-20'
evidence=base+'/loop-cache-oracle-evidence'
raise 'verified gate missing or evidence exists' unless File.file?(base+'/loop-cache-oracle-v2/DONE')&&!File.exist?(evidence)
FileUtils.mkdir_p(evidence)
%w[loop-cache-oracle loop-cache-oracle-v2 zero-branches/loop-oracle-review].each do |name|
 target=evidence+'/'+name
 FileUtils.mkdir_p(target)
 Dir.children(base+'/'+name).sort.each do |entry|
  path=base+'/'+name+'/'+entry
  FileUtils.cp(path,target) if File.file?(path)
 end
end
%w[verify-loop-cache-oracle.sh verify-loop-cache-oracle-v2.sh].each{|n|FileUtils.cp(base+'/'+n,evidence)}
FileUtils.cp(__FILE__,evidence)
FileUtils.cp(base+'/zero-branches/wider/checks/branch-family.log',evidence+'/original-zero-wider-failure.log')
FileUtils.cp(base+'/zero-branches/wider/revision',evidence+'/original-zero-revision')
%w[source-before-check inventory-before.sha256 tools.sha256].each{|n|FileUtils.cp(base+'/zero-branches/wider/'+n,evidence+'/original-zero-'+n)}
failed='/var/folders/5z/y3j28hyn6hv01p399x9lwmp00000gn/T/meh-darwin-arm64-bench.njpHhW'
Dir.glob(failed+'/loop-induction-cache*').select{|p|File.file?(p)}.each{|p|FileUtils.cp(p,evidence+'/candidate-'+File.basename(p))}
%w[loop_induction_cache.meh runner/checks/08_numeric_codegen.sh runner/checks/08_loop_cache.sh runner/loop-cache-homes.pl].each do |n|
 target=evidence+'/source/'+n
 FileUtils.mkdir_p(File.dirname(target))
 FileUtils.cp(root+'/bench/darwin-arm64/'+n,target)
end
text,err,status=Open3.capture3('git','-C',root,'show','HEAD:bench/darwin-arm64/runner/checks/08_numeric_codegen.sh')
raise err unless status.success?
File.write(evidence+'/original-numeric-codegen.sh',text)
File.write(evidence+'/README',"Main compiler source/std/scripts unchanged. Both existing loop entrypoints pass on direct/neon andLLVM, using one shared programme fixture setup and one stack-pipeline object for home/order checks; exactly3 traced build calls instead of6. Original candidate/predecessor cachedLoop has71 identical words; original wider test failure is retained, not relabelled. Parser checks register/stack provenance, numeric backedge/shared-exit addresses, exactlyone first initial home transfer, allowed later state retention, unit update, no recurrent cached-home access, matching exit writes and an excess stack target. Four actual-object mutations are rejected. Initial stack-only diagnostic run and final default-neon semantic run are separate. No project entrypoint/fixture added.\n")
files=Dir.glob(evidence+'/**/*').select{|p|File.file?(p)}.sort
File.write(evidence+'/SHA256SUMS',files.map{|p|"#{Digest::SHA256.file(p).hexdigest}  #{p.delete_prefix(evidence+'/')}\n"}.join)
raise 'archive failed' unless system('tar','-czf',report+'/loop-cache-evidence.tar.gz','-C',evidence,'.')
check=base+'/loop-cache-oracle-archive-check'
raise 'check exists' if File.exist?(check)
FileUtils.mkdir_p(check)
raise 'extract failed' unless system('tar','-xzf',report+'/loop-cache-evidence.tar.gz','-C',check)
Dir.chdir(check){raise 'archive verification failed' unless system('shasum','-a','256','-c','SHA256SUMS',out:base+'/loop-cache-oracle-archive-verification.log')}
%w[check.log build-calls.tsv].each{|n|FileUtils.cp(base+'/loop-cache-oracle-v2/'+n,report+'/loop-cache-'+n)}
puts "Verified #{files.size} loop-cache evidence files"
