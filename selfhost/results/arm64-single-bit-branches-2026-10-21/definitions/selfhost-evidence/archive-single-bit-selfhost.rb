require 'digest'
require 'fileutils'
require 'find'
base='/tmp/meh-arm64-resume-20261020/bloat-review'
source=base+'/single-bit-branches/selfhost'
report='/tmp/meh-arm64-single-bit-branches-20261021/bench/selfhost/results/arm64-single-bit-branches-2026-10-21'
evidence=base+'/single-bit-selfhost-evidence'
raise 'gate incomplete or evidence exists' unless File.file?(source+'/DONE')&&!File.exist?(evidence)
log=File.read(source+'/verify.log')
raise 'fixpoint proof absent' unless log.include?('ok: second and third builds have identical content (fixpoint)')
FileUtils.mkdir_p(evidence)
omitted=[]
Find.find(source) do |file|
 next if File.symlink?(file)
 if File.directory?(file)
  Find.prune if File.basename(file).end_with?('-cache')
  next
 end
 next unless File.file?(file)
 relative=file.delete_prefix(source+'/')
 if %w[stages/first stages/second stages/third].include?(relative)
  omitted << [relative,File.size(file),Digest::SHA256.file(file).hexdigest]
  next
 end
 target=evidence+'/selfhost/'+relative
 FileUtils.mkdir_p(File.dirname(target))
 FileUtils.cp(file,target)
end
raise 'three stage image identities missing' unless omitted.size==3
File.write(evidence+'/omitted-images.tsv',"file\tbytes\tsha256\n"+omitted.map{|r|r.join("\t")+"\n"}.join)
FileUtils.cp(base+'/selfhost-single-bit-branches.sh',evidence)
FileUtils.cp(__FILE__,evidence)
%w[selfhost-lib.sh normalise-macho.pl].each{|n|FileUtils.cp('/tmp/meh-arm64-single-bit-branches-20261021/scripts/'+n,evidence)}
files=Dir.glob(evidence+'/**/*').select{|f|File.file?(f)}.sort
File.write(evidence+'/SHA256SUMS',files.map{|f|"#{Digest::SHA256.file(f).hexdigest}  #{f.delete_prefix(evidence+'/')}\n"}.join)
raise 'archive failed' unless system('tar','-czf',report+'/selfhost-evidence.tar.gz','-C',evidence,'.')
check=base+'/single-bit-selfhost-archive-check'
raise 'check exists' if File.exist?(check)
FileUtils.mkdir_p(check)
raise 'extract failed' unless system('tar','-xzf',report+'/selfhost-evidence.tar.gz','-C',check)
Dir.chdir(check){raise 'archive check failed' unless system('shasum','-a','256','-c','SHA256SUMS',out:base+'/single-bit-selfhost-archive-verification.log')}
FileUtils.cp(source+'/verify.log',report+'/selfhost-verification.log')
puts "Verified #{files.size} self-host evidence files"
