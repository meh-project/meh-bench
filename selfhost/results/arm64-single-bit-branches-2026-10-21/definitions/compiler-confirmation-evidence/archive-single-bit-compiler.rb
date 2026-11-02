require 'csv'
require 'digest'
require 'fileutils'
require 'find'
mode=ARGV.fetch(0,'7')
marker,cohort,prefix,slug,summary,driver={
 '7'=>['MEASURED','seven-pairs','measurement-','compiler','paired-summary.tsv','measure-single-bit-branches.sh'],
 '15'=>['CONFIRMED','fifteen-pairs','confirmation-','compiler-confirmation','confirmation-summary.tsv','confirm-single-bit-compiler.sh']
}.fetch(mode){raise 'usage: archive-single-bit-compiler.rb [7|15]'}
raise 'unexpected extra arguments' if ARGV.size>1
base='/tmp/meh-arm64-resume-20261020/bloat-review'
work=base+'/single-bit-branches'
source=work+'/'+cohort
evidence=base+'/single-bit-'+slug+'-evidence'
report='/tmp/meh-arm64-single-bit-branches-20261021/bench/selfhost/results/arm64-single-bit-branches-2026-10-21'
raise 'cohort incomplete or evidence exists' unless File.file?(work+'/'+marker)&&File.file?(source+'/DONE')&&!File.exist?(evidence)
rows=CSV.read(source+'/samples.tsv',headers:true,col_sep:"\t")
expected=[['cold','1','baseline'],['cold','1','candidate']]
(1..mode.to_i).each do |n|
 order=n.odd? ? %w[baseline candidate] : %w[candidate baseline]
 order.each{|role|expected<<['warm',n.to_s,role]}
end
raise 'sample inventory/order differs' unless rows.map{|r|r.values_at('state','sample','builder')}==expected
raise 'invalid resource/size row' unless rows.all?{|r|Float(r['wall_s'])>0 && Integer(r['peak_rss_bytes'])>0 && Integer(r['executable_bytes'])>0}
FileUtils.mkdir_p(evidence)
sources=[[source,cohort]]
if mode=='15' && File.directory?(work+'/confirmation-sandbox-preflight-failure')
 failed=work+'/confirmation-sandbox-preflight-failure'
 raise 'missing preserved sandbox failure' unless File.file?(failed+'/failure.txt')
 sources<<[failed,'confirmation-sandbox-preflight-failure']
end
omitted=[]
sources.each do |input,label|
Find.find(input) do |file|
 next if File.symlink?(file)
 if File.directory?(file)
  Find.prune if File.basename(file).start_with?('cache')||File.basename(file).start_with?('validation-cache')
  next
 end
 next unless File.file?(file)
 relative=file.delete_prefix(input+'/')
 magic=(File.binread(file,4)||'').unpack('H*').first
 if %w[cffaedfe cefaedfe feedfacf feedface cafebabe bebafeca cafebabf bfbafeca].include?(magic)
  omitted<<[label+'/'+relative,File.size(file),Digest::SHA256.file(file).hexdigest]
  next
 end
 target=evidence+'/'+label+'/'+relative
 FileUtils.mkdir_p(File.dirname(target))
 FileUtils.cp(file,target)
end
end
File.write(evidence+'/omitted-images.tsv',"file\tbytes\tsha256\n"+omitted.sort.map{|r|r.join("\t")+"\n"}.join)
Dir.glob(work+'/'+prefix+'*').select{|p|File.file?(p)}.each{|p|FileUtils.cp(p,evidence)}
[marker,summary].each{|n|FileUtils.cp(work+'/'+n,evidence)}
[base+'/'+driver,'/tmp/meh-arm64-resume-20261019/summarise-pairs.rb','/Users/orb/src/meh/bench/selfhost/compare-builders.sh',__FILE__].each{|p|FileUtils.cp(p,evidence)}
%w[selfhost-lib.sh normalise-macho.pl runtime-object-hashes.sh normalise-runtime-object.pl].each{|n|FileUtils.cp('/Users/orb/src/meh/scripts/'+n,evidence)}
FileUtils.cp('/Users/orb/src/meh/bench/darwin-arm64/performance/medians.awk',evidence)
files=Dir.glob(evidence+'/**/*').select{|p|File.file?(p)}.sort
File.write(evidence+'/SHA256SUMS',files.map{|p|"#{Digest::SHA256.file(p).hexdigest}  #{p.delete_prefix(evidence+'/')}\n"}.join)
raise 'tar failed' unless system('tar','-czf',report+'/'+slug+'-evidence.tar.gz','-C',evidence,'.')
check=base+'/single-bit-'+slug+'-archive-check'
raise 'check exists' if File.exist?(check)
FileUtils.mkdir_p(check)
raise 'extract failed' unless system('tar','-xzf',report+'/'+slug+'-evidence.tar.gz','-C',check)
Dir.chdir(check){raise 'manifest failed' unless system('shasum','-a','256','-c','SHA256SUMS',out:base+'/single-bit-'+slug+'-archive-verification.log')}
FileUtils.cp(work+'/'+summary,report+'/'+slug+'-summary.tsv')
puts "Verified #{files.size} compiler evidence files and #{expected.size} exact ordered observations; initial rows remain separate."
