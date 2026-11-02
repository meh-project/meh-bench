require 'csv'
require 'digest'
require 'fileutils'
base='/tmp/meh-arm64-resume-20261020/bloat-review'
work=base+'/single-bit-branches'
report='/tmp/meh-arm64-single-bit-branches-20261021/bench/selfhost/results/arm64-single-bit-branches-2026-10-21'
out=base+'/single-bit-image-resource-evidence-v2'
raise 'evidence output exists' if File.exist?(out)
raise 'missing completed diagnostics' unless %w[resource-validation image-stack-analysis-v2 programme-resources].all?{|name|File.file?(work+'/'+name+'/DONE')}
fixtures=File.readlines(work+'/programmes/fixtures.txt',chomp:true)
expected=fixtures.product(%w[baseline-direct darwin-arm64 llvm]).sort
rss=CSV.read(work+'/programme-resources/summary.tsv',headers:true,col_sep:"\t").map{|r|r}
stack=CSV.read(work+'/image-stack-analysis-v2/summary.tsv',headers:true,col_sep:"\t").map{|r|r}
[rss,stack].each{|rows|raise 'diagnostic inventory mismatch' unless rows.map{|r|r.values_at('fixture','backend')}.sort==expected}
raise 'invalid resource observation' unless rss.all?{|r|r['status']=='0' && Integer(r['reported_programme_maxrss_bytes'])>0}
regions=CSV.read(work+'/image-stack-analysis-v2/regions.tsv',headers:true,col_sep:"\t").map{|r|r}
raise 'wrong metadata coverage' unless regions.all?{|r|r['boundary']==(r['backend']=='llvm' ? 'unwind-record' : 'linker-start')}
FileUtils.mkdir_p(out)
%w[resource-validation image-stack-analysis-v2 programme-resources].each{|name|FileUtils.cp_r(work+'/'+name,out)}
%w[inventory-single-bit-image-stacks.rb observe-single-bit-programme-resources.sh inspect-single-bit-resources.sh].each{|name|FileUtils.cp(base+'/'+name,out)}
FileUtils.cp(__FILE__,out)
File.open(out+'/llvm-link-metadata.txt','w') do |file|
 file.puts 'Observed current source flag explaining the missing LLVM linker-start table; no compiler change made.'
 File.foreach('/Users/orb/src/meh/mehc/build_core.meh').with_index(1){|line,n|file.puts "mehc/build_core.meh:#{n}:#{line}" if line.include?('-no_function_starts')}
end
File.write(out+'/policy',"All39 prepared images reused for static inspection and one separate programme resource observation each; no compiler build. Direct26images use linker-start regions, LLVM13 use coarser compact-unwind records because LLVM link explicitly disables function starts. Region schemas are labelled; not exact source functions, frame sizes, live stack or callee depth. Constant SP decrement sums can overcount paths; other SP writes are explicit. Includes linked runtime/native text on all backends. Standalone time-l programme is immediate measured child, timeout outside; single job RSS observations are neither heap bytes nor repeated statistical memory comparisons. Raw source/producer/tool/image/fixture/status/closing identities retained. No speed, RAM or promotion claim.\n")
files=Dir.glob(out+'/**/*',File::FNM_DOTMATCH).select{|file|File.file?(file)}.sort
File.write(out+'/SHA256SUMS',files.map{|file|"#{Digest::SHA256.file(file).hexdigest}  #{file.delete_prefix(out+'/')}\n"}.join)
raise 'tar failed' unless system('tar','-czf',report+'/image-resource-evidence.tar.gz','-C',out,'.')
check=base+'/single-bit-image-resource-archive-check'
raise 'extraction output exists' if File.exist?(check)
FileUtils.mkdir_p(check)
raise 'extract failed' unless system('tar','-xzf',report+'/image-resource-evidence.tar.gz','-C',check)
Dir.chdir(check){raise 'manifest differs' unless system('shasum','-a','256','-c','SHA256SUMS',out:base+'/single-bit-image-resource-archive-verification.log')}
FileUtils.cp(work+'/programme-resources/summary.tsv',report+'/programme-resource-observations.tsv')
FileUtils.cp(work+'/image-stack-analysis-v2/summary.tsv',report+'/stack-region-summary.tsv')
FileUtils.cp(work+'/image-stack-analysis-v2/policy.txt',report+'/stack-region-policy.txt')
puts "Archived and verified #{files.size} image/resource evidence files; all39 per-backend rows and boundary coverage validated"
