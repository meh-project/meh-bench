require 'csv'
require 'digest'
require 'fileutils'
require 'open3'
ROOT='/Users/orb/src/meh'
WORK='/tmp/meh-codegen-overhaul/coro-loop-cache'
DEST=WORK+'/compiler-build-record'

def copy_files(src,dst,patterns)
 FileUtils.mkdir_p(dst)
 patterns.each { |pattern| Dir.glob(src+'/'+pattern).select { |p| File.file?(p) }.each { |p| FileUtils.cp(p,dst) } }
end

def resources(path)
 text=File.read(path)
 times=text.match(/^\s*([0-9.]+)\s+real\s+([0-9.]+)\s+user\s+([0-9.]+)\s+sys$/)
 rss=text.match(/^\s*(\d+)\s+maximum resident set size$/)
 raise "incomplete resources: #{path}" unless times && rss
 [Float(times[1]),Float(times[2]),Float(times[3]),Integer(rss[1])]
end

strict=WORK+'/compiler-builders-neon'
if ARGV.include?('strict')
 raise 'strict stop not verified' unless File.exist?(strict+'/STOP-VERIFIED')
 out=DEST+'/strict-stop'
 copy_files(strict,out,%w[STOP-VERIFIED *.resources *.validation *.version *.sha256 *validation-after-stop *.runtime-sha256 *.runtime-members samples.tsv normalised-hashes.tsv revision worktree-status host tool-environment archive-tool pipeline output-sections.txt])
 FileUtils.cp(WORK+'/compiler-builders-neon.log',out+'/run.log')
 revision=File.read(strict+'/revision').strip
 raise 'invalid revision' unless revision.match?(/\A[0-9a-f]{40}\z/)
 runner,error,status=Open3.capture3('git','-C',ROOT,'show',revision+':bench/selfhost/compare-builders.sh')
 raise error unless status.success?
 File.write(out+'/runner.sh',runner)
 CSV.open(out+'/cold-observations.tsv','w',col_sep:"\t") do |f|
  f << %w[builder wall_s user_s system_s peak_rss_KiB executable_bytes]
  %w[baseline candidate].each do |builder|
   values=resources(strict+"/cold-1-#{builder}.resources")
   f << [builder,*values[0,3],values[3]/1024,File.size(strict+"/#{builder}-output")]
  end
 end
 puts 'Archived both strict-stop cold observations; excluded from warm statistics'
 exit
end

src=WORK+'/compiler-builders-neon-independent'
raise 'comparison is not complete' unless File.exist?(src+'/DONE')
rows=CSV.read(src+'/samples.tsv',headers:true,col_sep:"\t")
raise 'build count' unless rows.size==16 && rows.count { |r| r['state']=='cold' }==2
keys=rows.map { |r| r.values_at('state','sample','builder') }
raise 'duplicate observations' unless keys.uniq.size==16
hashes=CSV.read(src+'/normalised-hashes.tsv',headers:true,col_sep:"\t")
raise 'hash count' unless hashes.size==16
hashes_by_key=hashes.to_h { |r| [r.values_at('state','sample','builder'),r['normalised_sha256']] }
raise 'hash identities' unless hashes_by_key.keys.sort==keys.sort
reference_runtime=File.read(src+'/cold-1-baseline.runtime-sha256')
raise 'empty runtime identity' if reference_runtime.empty?
rows.each do |r|
 prefix=src+"/#{r['state']}-#{r['sample']}-#{r['builder']}"
 actual=resources(prefix+'.resources')
 values=r.values_at('wall_s','user_s','system_s').map { |v| Float(v) }+[Integer(r['peak_rss_bytes'])]
 raise 'resource mismatch' unless actual==values
 raise 'runtime mismatch' unless File.read(prefix+'.runtime-sha256')==reference_runtime
 raise 'functional check missing' unless File.read(prefix+'.validation').match?(/arm64_reachability_edges[.]meh ok /)
 golden=File.read(src+"/golden-#{r['builder']}.sha256").strip
 raise 'normalised image changed' unless hashes_by_key.fetch(r.values_at('state','sample','builder'))==golden
end
raise 'sources changed' unless File.read(src+'/sources.sha256')==File.read(src+'/sources-after.sha256')
%w[baseline candidate].each do |builder|
 samples=rows.select { |r| r['builder']==builder && r['state']=='warm' }
 raise 'warm sample identities' unless samples.map { |r| Integer(r['sample']) }.sort==(1..7).to_a
 raise 'smoke stdout' unless File.read(src+"/cold-1-#{builder}.smoke.stdout")=="coroutine loop cache ok\n"
 raise 'smoke leak report' unless File.read(src+"/cold-1-#{builder}.smoke.stderr")=="meh leak report: 0 object(s) never freed (0 bytes total)\n"
end
out=DEST+'/per-builder'
copy_files(src,out,%w[DONE *.tsv *.sha256 *.resources *.validation *.log *.stdout *.stderr *.version *-validation revision worktree-status host tool-environment archive-tool pipeline output-policy process-identity])
FileUtils.cp(WORK+'/compiler-builders-neon-independent.log',out+'/run.log')
FileUtils.cp(ROOT+'/bench/selfhost/compare-builders.sh',out+'/runner.sh')
FileUtils.cp(ROOT+'/bench/darwin-arm64/performance/medians.awk',out+'/medians.awk')
CSV.open(out+'/summary.tsv','w',col_sep:"\t") do |f|
 f << %w[builder warm_samples median_wall_s minimum_wall_s maximum_wall_s p95_wall_s median_user_s median_system_s median_peak_rss_KiB minimum_peak_rss_KiB maximum_peak_rss_KiB median_executable_bytes]
 medians=CSV.read(src+'/medians.tsv',col_sep:"\t").to_h { |r| [r[1],r] }
 %w[baseline candidate].each do |builder|
  rs=rows.select { |r| r['builder']==builder && r['state']=='warm' }
  metrics=%w[wall_s user_s system_s peak_rss_bytes executable_bytes].map { |key| rs.map { |r| Float(r[key]) }.sort }
  wall,user,system_cpu,rss,size=metrics
  old=medians.fetch(builder)
  [wall[3],user[3],system_cpu[3],rss[3]].zip(old[4,4]).each { |a,b| raise 'median mismatch' unless (a-Float(b)).abs<0.000001 }
  f << [builder,7,wall[3],wall[0],wall[-1],wall[(0.95*7).ceil-1],user[3],system_cpu[3],rss[3]/1024,rss[0]/1024,rss[-1]/1024,size[3].to_i]
 end
end
puts 'Re-derived all 16 build observations, 14 warm samples and both smoke checks; outputs stable per builder and all native runtime objects identical'
