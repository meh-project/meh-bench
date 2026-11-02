require 'fileutils'
require 'digest'
require 'find'
base='/tmp/meh-arm64-resume-20261020/bloat-review'
source=base+'/zero-branches/wider-v3'
evidence=base+'/zero-wider-evidence'
report='/tmp/meh-arm64-zero-branches-20261020/bench/selfhost/results/arm64-zero-branches-2026-10-20'
raise 'gate incomplete or evidence exists' unless File.file?(source+'/DONE')&&!File.exist?(evidence)
names=%w[branch-family machine-pipeline undefined-sanitiser address-sanitiser llvm-shared-c-abi direct-shared-c-abi interface-library-abi closure-adapters profile-callback coroutine-calls coroutine-scopes coroutine-growth-cancel gzip-both]
raise 'incorrect gate inventory' unless File.readlines(source+'/summary',chomp:true)==names.map{|n|n+' passed'}
FileUtils.mkdir_p(evidence)
omitted=[]
Find.find(source) do |file|
 next if File.symlink?(file)
 if File.directory?(file)
  name=File.basename(file)
  Find.prune if name=='bin'||name=='lib'||name.start_with?('cache')
  next
 end
 next unless File.file?(file)
 relative=file.delete_prefix(source+'/')
 magic=(File.binread(file,4) || '').unpack('H*').first
 if %w[cffaedfe cefaedfe feedfacf feedface cafebabe bebafeca cafebabf bfbafeca].include?(magic)
  omitted << [relative,File.size(file),Digest::SHA256.file(file).hexdigest]
  next
 end
 target=evidence+'/wider-v3/'+relative
 FileUtils.mkdir_p(File.dirname(target))
 FileUtils.cp(file,target)
end
File.write(evidence+'/omitted-programmes.tsv',"file\tbytes\tsha256\n"+omitted.map{|r|r.join("\t")+"\n"}.join)
%w[run-wider-zero-branches-v3.sh coroutines-compact-rollback.sh].each{|n|FileUtils.cp(base+'/'+n,evidence)}
FileUtils.cp(__FILE__,evidence)
FileUtils.cp('/tmp/meh-arm64-resume-20261019/arm64-addsub-immediates/broad-validation/controls/compiler.sh',evidence)
FileUtils.cp('/tmp/meh-arm64-resume-20261019/llvm-ir-fragments/validation/controls/gzip-compiler.sh',evidence)
%w[wider wider-v2].each do |old|
 dir=evidence+'/earlier-failed/'+old
 FileUtils.mkdir_p(dir)
 %w[checks/branch-family.log revision status-before inventory-before.sha256 tools.sha256].each do |name|
  original=base+'/zero-branches/'+old+'/'+name
  target=dir+'/'+name
  FileUtils.mkdir_p(File.dirname(target))
  FileUtils.cp(original,target)
 end
end
files=Dir.glob(evidence+'/**/*').select{|p|File.file?(p)}.sort
File.write(evidence+'/SHA256SUMS',files.map{|p|"#{Digest::SHA256.file(p).hexdigest}  #{p.delete_prefix(evidence+'/')}\n"}.join)
raise 'tar failed' unless system('tar','-czf',report+'/wider-evidence.tar.gz','-C',evidence,'.')
check=base+'/zero-wider-archive-check'
raise 'check exists' if File.exist?(check)
FileUtils.mkdir_p(check)
raise 'extract failed' unless system('tar','-xzf',report+'/wider-evidence.tar.gz','-C',check)
Dir.chdir(check){raise 'archive check failed' unless system('shasum','-a','256','-c','SHA256SUMS',out:base+'/zero-wider-archive-verification.log')}
FileUtils.cp(source+'/summary',report+'/wider-verification.txt')
puts "Verified #{files.size} wider evidence files; earlier failed runs remain separate."
