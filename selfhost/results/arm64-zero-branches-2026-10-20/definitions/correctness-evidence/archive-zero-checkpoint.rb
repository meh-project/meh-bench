require 'digest'
require 'fileutils'
require 'find'
require 'open3'
base='/tmp/meh-arm64-resume-20261020/bloat-review'
work=base+'/zero-branches'
tree='/tmp/meh-arm64-zero-branches-20261020'
report=tree+'/bench/selfhost/results/arm64-zero-branches-2026-10-20'
evidence=base+'/zero-checkpoint-evidence'
raise 'required validation missing' unless %w[build focused-v3 policies].all?{|n|File.file?(work+'/'+n+'/DONE')}
raise 'evidence exists' if File.exist?(evidence)
FileUtils.mkdir_p(evidence)
FileUtils.mkdir_p(report)
omitted=[]
%w[build focused focused-v2 focused-v3 policies predecessor-local-cache].each do |directory|
 Find.find(work+'/'+directory) do |file|
  next if File.symlink?(file)
  if File.directory?(file)
   Find.prune if File.basename(file)=='cache'
   next
  end
  next unless File.file?(file)
  relative=file.delete_prefix(work+'/')
  if File.basename(file)=='mehc'
   omitted<<[relative,File.size(file),Digest::SHA256.file(file).hexdigest]
   next
  end
  target=evidence+'/'+relative
  FileUtils.mkdir_p(File.dirname(target))
  FileUtils.cp(file,target)
 end
end
raise 'expected omitted freshcompiler' unless omitted.size==1
File.write(evidence+'/omitted-compiler.tsv',"file\tbytes\tsha256\n"+omitted.map{|r|r.join("\t")+"\n"}.join)
%w[build-zero-branches.sh check-zero-branches.sh check-zero-branches-v2.sh check-zero-branches-v3.sh check-zero-policies.sh prepare-zero-tests.rb extend-zero-shapes.rb].each{|n|FileUtils.cp(base+'/'+n,evidence)}
FileUtils.cp(__FILE__,evidence)
patch,err,status=Open3.capture3('git','-C',tree,'diff','--binary')
raise err unless status.success?
File.write(evidence+'/validated-source.patch',patch)
%w[mehc/arm64_constant_branches.meh mehc/arm64_backend.meh mehc/build_cache.meh bench/darwin-arm64/local_scalar_local_cache.meh bench/darwin-arm64/runner/checks/08_numeric_codegen.sh].each do |n|
 target=evidence+'/source/'+n
 FileUtils.mkdir_p(File.dirname(target))
 FileUtils.cp(tree+'/'+n,target)
end
entries=Dir.glob(evidence+'/**/*').select{|p|File.file?(p)}.sort
File.write(evidence+'/SHA256SUMS',entries.map{|p|"#{Digest::SHA256.file(p).hexdigest}  #{p.delete_prefix(evidence+'/')}\n"}.join)
raise 'archive failed' unless system('tar','-czf',report+'/correctness-evidence.tar.gz','-C',evidence,'.')
check=base+'/zero-checkpoint-archive-check'
raise 'check exists' if File.exist?(check)
FileUtils.mkdir_p(check)
raise 'extract failed' unless system('tar','-xzf',report+'/correctness-evidence.tar.gz','-C',check)
Dir.chdir(check){raise 'verification failed' unless system('shasum','-a','256','-c','SHA256SUMS',out:base+'/zero-checkpoint-archive-verification.log')}
FileUtils.cp(work+'/policies/summary.tsv',report+'/policy-objects.tsv')
FileUtils.cp(work+'/focused-v3/check.log',report+'/focused-verification.log')
puts "Archived and verified #{entries.size} zero-branch correctness evidence files"
