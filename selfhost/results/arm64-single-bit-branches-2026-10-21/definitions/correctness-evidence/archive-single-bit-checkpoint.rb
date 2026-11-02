require 'digest'
require 'fileutils'
require 'find'
require 'open3'
base='/tmp/meh-arm64-resume-20261020/bloat-review'
work=base+'/single-bit-branches'
tree='/tmp/meh-arm64-single-bit-branches-20261021'
report=tree+'/bench/selfhost/results/arm64-single-bit-branches-2026-10-21'
evidence=base+'/single-bit-checkpoint-evidence'
raise 'validation missing' unless %w[build focused-v1 policies range].all?{|n|File.file?(work+'/'+n+'/DONE')}
raise 'archive exists' if File.exist?(evidence)
FileUtils.mkdir_p(evidence)
FileUtils.mkdir_p(report)
omitted=[]
%w[build focused-v1 policies range range-before-bash-array-fix].each do |directory|
 Find.find(work+'/'+directory) do |file|
  raise "unexpected symlink #{file}" if File.symlink?(file)
  if File.directory?(file)
   Find.prune if File.basename(file)=='cache'
   next
  end
  next unless File.file?(file)
  relative=file.delete_prefix(work+'/')
  if %w[mehc program].include?(File.basename(file))
   omitted << [relative,File.size(file),Digest::SHA256.file(file).hexdigest]
   next
  end
  target=evidence+'/'+relative
  FileUtils.mkdir_p(File.dirname(target))
  FileUtils.cp(file,target)
 end
end
raise 'wrong omitted payload count' unless omitted.length==4
File.write(evidence+'/omitted-binaries.tsv',"file\tbytes\tsha256\n"+omitted.map{|r|r.join("\t")+"\n"}.join)
%w[build-single-bit-branches.sh check-single-bit-branches.sh check-single-bit-policies.sh check-single-bit-range.sh capture-addsub-compact-link.sh].each{|n|FileUtils.cp(base+'/'+n,evidence)}
FileUtils.cp(__FILE__,evidence)
patch,err,status=Open3.capture3('git','-C',tree,'diff','--binary')
raise err unless status.success?
File.write(evidence+'/validated-source.patch',patch)
%w[mehc/arm64_constant_branches.meh mehc/build_cache.meh bench/darwin-arm64/local_scalar_local_cache.meh bench/darwin-arm64/runner/checks/08_numeric_codegen.sh].each do |n|
 target=evidence+'/source/'+n
 FileUtils.mkdir_p(File.dirname(target));FileUtils.cp(tree+'/'+n,target)
end
entries=Dir.glob(evidence+'/**/*').select{|p|File.file?(p)}.sort
File.write(evidence+'/SHA256SUMS',entries.map{|p|"#{Digest::SHA256.file(p).hexdigest}  #{p.delete_prefix(evidence+'/')}\n"}.join)
raise 'archive failed' unless system('tar','-czf',report+'/correctness-evidence.tar.gz','-C',evidence,'.')
check=base+'/single-bit-checkpoint-archive-check'
raise 'check exists' if File.exist?(check)
FileUtils.mkdir_p(check)
raise 'extract failed' unless system('tar','-xzf',report+'/correctness-evidence.tar.gz','-C',check)
Dir.chdir(check){raise 'verification failed' unless system('shasum','-a','256','-c','SHA256SUMS',out:base+'/single-bit-checkpoint-archive-verification.log')}
FileUtils.cp(work+'/policies/summary.tsv',report+'/policy-objects.tsv')
FileUtils.cp(work+'/range/summary.tsv',report+'/range-branches.tsv')
FileUtils.cp(work+'/focused-v1/check.log',report+'/focused-verification.log')
puts "Archived and verified #{entries.size} single-bit correctness files"
