require 'fileutils'
require 'digest'
require 'find'
base='/tmp/meh-arm64-resume-20261020/bloat-review'
source=base+'/single-bit-branches/wider'
evidence=base+'/single-bit-wider-evidence'
report='/tmp/meh-arm64-single-bit-branches-20261021/bench/selfhost/results/arm64-single-bit-branches-2026-10-21'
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
 target=evidence+'/wider/'+relative
 FileUtils.mkdir_p(File.dirname(target))
 FileUtils.cp(file,target)
end
File.write(evidence+'/omitted-programmes.tsv',"file\tbytes\tsha256\n"+omitted.map{|r|r.join("\t")+"\n"}.join)
%w[run-wider-single-bit-branches.sh coroutines-compact-rollback.sh].each{|n|FileUtils.cp(base+'/'+n,evidence)}
FileUtils.cp(__FILE__,evidence)
FileUtils.cp('/tmp/meh-arm64-resume-20261019/arm64-addsub-immediates/broad-validation/controls/compiler.sh',evidence)
FileUtils.cp('/tmp/meh-arm64-resume-20261019/llvm-ir-fragments/validation/controls/gzip-compiler.sh',evidence)
files=Dir.glob(evidence+'/**/*').select{|p|File.file?(p)}.sort
File.write(evidence+'/SHA256SUMS',files.map{|p|"#{Digest::SHA256.file(p).hexdigest}  #{p.delete_prefix(evidence+'/')}\n"}.join)
raise 'tar failed' unless system('tar','-czf',report+'/wider-evidence.tar.gz','-C',evidence,'.')
check=base+'/single-bit-wider-archive-check'
raise 'check exists' if File.exist?(check)
FileUtils.mkdir_p(check)
raise 'extract failed' unless system('tar','-xzf',report+'/wider-evidence.tar.gz','-C',check)
Dir.chdir(check){raise 'archive check failed' unless system('shasum','-a','256','-c','SHA256SUMS',out:base+'/single-bit-wider-archive-verification.log')}
FileUtils.cp(source+'/summary',report+'/wider-verification.txt')
puts "Verified #{files.size} wider evidence files."
