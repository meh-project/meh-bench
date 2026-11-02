require 'digest';require 'fileutils';require 'find'
base='/tmp/meh-arm64-resume-20261020/bloat-review'
work=base+'/single-bit-branches'
tree='/tmp/meh-arm64-single-bit-branches-20261021'
report=tree+'/bench/selfhost/results/arm64-single-bit-branches-2026-10-21'
evidence=base+'/single-bit-width-evidence'
raise 'missing checks or existing archive' unless %w[width-language focused-v2].all?{|n|File.file?(work+'/'+n+'/DONE')}&&!File.exist?(evidence)
FileUtils.mkdir_p(evidence)
%w[width-language focused-v2].each do |dir|
 Find.find(work+'/'+dir) do |file|
  raise 'unexpected symlink' if File.symlink?(file)
  next unless File.file?(file)
  target=evidence+'/'+file.delete_prefix(work+'/')
  FileUtils.mkdir_p(File.dirname(target));FileUtils.cp(file,target)
 end
end
%w[check-single-bit-width-language.sh check-single-bit-widths.sh].each{|n|FileUtils.cp(base+'/'+n,evidence)}
FileUtils.cp(__FILE__,evidence)
FileUtils.cp(work+'/wider/inventory-after.sha256',evidence+'/original-broad-inputs.sha256')
%w[bench/darwin-arm64/local_scalar_local_cache.meh bench/darwin-arm64/runner/checks/08_numeric_codegen.sh].each do |name|
 target=evidence+'/source/'+name
 FileUtils.mkdir_p(File.dirname(target));FileUtils.cp(tree+'/'+name,target)
end
files=Dir.glob(evidence+'/**/*').select{|p|File.file?(p)}.sort
File.write(evidence+'/SHA256SUMS',files.map{|p|"#{Digest::SHA256.file(p).hexdigest}  #{p.delete_prefix(evidence+'/')}\n"}.join)
raise 'archive failed' unless system('tar','-czf',report+'/width-conversion-evidence.tar.gz','-C',evidence,'.')
check=base+'/single-bit-width-archive-check'
raise 'check exists' if File.exist?(check)
FileUtils.mkdir_p(check)
raise 'extract failed' unless system('tar','-xzf',report+'/width-conversion-evidence.tar.gz','-C',check)
Dir.chdir(check){raise 'checksum failure' unless system('shasum','-a','256','-c','SHA256SUMS',out:base+'/single-bit-width-archive-verification.log')}
FileUtils.cp(work+'/focused-v2/check.log',report+'/width-conversion-verification.log')
FileUtils.cp(work+'/focused-v2/changed-test-inputs.tsv',report+'/width-conversion-input-changes.tsv')
puts "Archived and verified #{files.length} width/conversion evidence files"
