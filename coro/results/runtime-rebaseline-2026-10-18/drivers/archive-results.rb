require 'csv'
require 'digest'
require 'fileutils'
require 'open3'
ROOT='/Users/orb/src/meh'
WORK='/tmp/meh-codegen-overhaul/coro-loop-cache'
DEST=ROOT+'/bench/coro/results/runtime-rebaseline-2026-10-18'
raise 'record already exists' if File.exist?(DEST)
def run(*args)
 out,err,status=Open3.capture3(*args)
 raise "#{args.first}: #{err}" unless status.success?
 out
end
def rows(path)
 CSV.read(path,headers:true,col_sep:"\t").map(&:to_h)
end
reg=WORK+'/registered-rebaseline'
route=WORK+'/numeric-routing-diagnostic'
lock=WORK+'/lock-diagnostics-current'
[reg+'/timing/DONE',route+'/DONE',lock+'/DONE'].each { |p| raise 'incomplete dataset' unless File.size?(p) }
r=rows(reg+'/timing/samples.tsv'); d=rows(route+'/samples.tsv')
raise 'wrong sample counts' unless r.size==792 && d.size==384
[r,d].each { |rs| raise 'duplicate rows' unless rs.map { |x| x.values.take(rs==r ? 5 : 7) }.uniq.size==rs.size }
# Reparse every ordinary observation, including completion/worker reports and stderr.
r.each do |x|
 p=reg+'/timing/'+%w[sample fixture tasks workers variant].map { |k| x.fetch(k) }.join('-')
 raise 'ordinary stderr' unless File.zero?(p+'.stderr')
 lines=File.readlines(p+'.stdout',chomp:true)
 fields=lines.fetch(0).split
 raise 'wrong completion' unless fields.take(4)==[x['fixture'],x['tasks'],'->',x['tasks']]
 if x['fixture']=='spawnwarm'
  n=Integer(fields.fetch(5)); w=Integer(x['workers'])
  raise 'bad worker report' unless fields.size==6 && fields[4]=='workers' && n.between?(w>1 ? 2 : 1,w)
 else
  raise 'bad fanout report' unless fields.size==4
 end
 raise 'sample/output mismatch' unless lines.size==3 && lines[1]=="bench_time_ns #{x['elapsed_ns']}" && lines[2]=="bench_peak_rss_bytes #{x['peak_rss_bytes']}" && Integer(x['elapsed_ns'])>0 && Integer(x['peak_rss_bytes'])>0
end
d.each do |x|
 p=route+'/observations/'+%w[sample family workers warm share_threshold take_batch variant].map { |k| x.fetch(k) }.join('-')
 raise 'routing stderr' unless File.zero?(p+'.stderr')
 parsed=run('ruby',route+'/parse-output.rb',p+'.stdout',x['family'],'16000000',x['workers'],x['warm'],x['share_threshold'],x['take_batch']).strip
 raise 'routing parser mismatch' unless parsed==%w[elapsed_ns peak_rss_bytes workers_observed maximum_inflight_kernels events].map { |k| x.fetch(k) }.join("\t")
end
# Rebuild the complete existing lock table from raw reports, preserving row order.
actual=File.readlines(lock+'/summary.tsv')
rebuilt=[actual.first]
%w[fanout spawnwarm].each do |f|
 [1,2,4,10].each do |w|
  [128,1024].each do |rate|
   rebuilt << run('awk','-v',"workload=#{f}",'-v',"workers=#{w}",'-v',"rate=#{rate}",'-f',ROOT+'/bench/coro/lock-summary.awk',"#{lock}/#{f}-#{w}-#{rate}.stderr")
  end
 end
end
raise 'lock summary mismatch' unless rebuilt.join.lines.drop(1).sort==actual.drop(1).sort
%w[fanout spawnwarm].each { |f| raise 'caller objects differ' unless File.binread("#{reg}/objects/#{f}-baseline.o")==File.binread("#{reg}/objects/#{f}-candidate.o") }
# Recheck available immutable binary/source guards; stdlib manifests are relative.
[[reg,%w[builders.sha256 programs.sha256 inputs.sha256]],[route,%w[builder.sha256 programs.sha256 sources.sha256]],[lock,%w[tools.sha256 inputs.sha256]]].each do |dir,names|
 names.each do |name|
  path=dir+'/'+name
  next unless File.exist?(path)
  File.foreach(path) do |line|
   hash,p=line.chomp.split(/\s+/,2)
   p=File.expand_path(p,dir)
   raise "changed guarded input #{p}" unless Digest::SHA256.file(p).hexdigest==hash
  end
 end
end
FileUtils.mkdir_p(DEST)
[['registered',reg],['routing',route],['locks',lock]].each do |name,source|
 target=DEST+'/'+name; FileUtils.mkdir_p(target)
 # Keep text provenance and actual source inputs; omit binaries, caches and full library copies.
 files=Dir.glob(source+'/**/*',File::FNM_DOTMATCH).select do |p|
  next false unless File.file?(p)
  rel=p.delete_prefix(source+'/')
  next false if rel.match?(%r{\A(?:cache|stdlib|builders)/})
  base=File.basename(p)
  base.match?(/\.(?:tsv|sha256|members|log|stdout|stderr|parsed|disassembly|meh|rb|c|h|awk|sh)\z/) || base.match?(/validation|\A(?:DONE|PREPARED|host|revision|source-revision|compiler.version|expected-leaks|probe-test.summary)\z/)
 end
 list=DEST+"/#{name}-files.txt"
 File.write(list,files.map { |p| p.delete_prefix(source+'/') }.sort.join("\n")+"\n")
 run('tar','-czf',target+'/evidence.tar.gz','-C',source,'-T',list)
 FileUtils.rm(list)
 %w[samples.tsv summary.tsv equivalence.tsv normalised-hashes.tsv host revision].each do |base|
  p=source+'/'+base
  p=source+'/timing/'+base if name=='registered' && base=='samples.tsv'
  FileUtils.cp(p,target+'/'+base) if File.file?(p)
 end
end
FileUtils.mkdir_p(DEST+'/drivers')
%w[prepare-registered-rebaseline.sh measure-registered-rebaseline.sh check-registered-parser.rb prepare-routing-diagnostic.rb run-routing-diagnostic.sh run-registered-after-builders.sh].each { |p| FileUtils.cp(WORK+'/'+p,DEST+'/drivers/'+p) }
%w[lock-profile.sh lock-summary.awk].each { |p| FileUtils.cp(ROOT+'/bench/coro/'+p,DEST+'/drivers/'+p) }
# Preserve the exact private runtime modification as a patch, not a production change.
patch=''
%w[coro.meh sched.meh].each do |f|
 a=ROOT+'/stdlib/runtime/'+f; b=route+'/stdlib/runtime/'+f
 out,err,s=Open3.capture3('diff','-U0','--label','a/stdlib/runtime/'+f,'--label','b/stdlib/runtime/'+f,a,b)
 raise err unless [0,1].include?(s.exitstatus)
 patch+=out
end
File.write(DEST+'/routing/diagnostic-runtime.patch',patch)
File.write(DEST+'/verification.txt',"Verified 792 registered observations, 384 routing observations and all 16 lock reports.\nReparsed completions, worker reports, routing events, timings and RSS against raw stdout; ordinary stderr is empty.\nRecomputed lock summary and verified registered caller object equality and available source/builder/program guards.\nNo new benchmark execution or runtime source change in this archival phase.\n")
puts DEST
