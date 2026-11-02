require 'csv'
require 'digest'
require 'fileutils'
require 'open3'
root='/Users/orb/src/meh'
source='/tmp/meh-codegen-overhaul/coro-loop-cache/park-publication-prototype'
target=root+'/bench/coro/results/park-publication-2026-10-18'
raise 'archive already exists' if File.exist?(target)
cohorts={'pilot'=>[192,3,'candidate'],'confirmation'=>[704,11,'candidate2'],'regressions'=>[180,15,'candidate2'],'third-confirmation'=>[704,11,'candidate3'],'third-regressions'=>[210,15,'candidate3'],'fourth-confirmation'=>[704,11,'candidate4'],'fourth-registered15'=>[720,15,'candidate4']}
total=0
cohorts.each do |name,(expected,repeats,variant)|
 dir=source+'/'+name
 raise 'missing completion' unless File.size?(dir+'/DONE')
 rows=CSV.read(dir+'/samples.tsv',headers:true,col_sep:"\t").map(&:to_h)
 raise 'wrong sample count' unless rows.size==expected
 rows.group_by { |r| %w[fixture count family workers variant].map { |k| r.fetch(k) } }.each_value do |group|
  raise 'missing/duplicate paired samples' unless group.map { |r| Integer(r.fetch('sample')) }.sort==(1..repeats).to_a
 end
 rows.each do |r|
  raise 'unknown variant' unless ['baseline',variant].include?(r['variant'])
  prefix=dir+'/'+%w[sample fixture count family workers variant].map { |k| r.fetch(k) }.join('-')
  raise 'nonempty stderr' unless File.zero?(prefix+'.stderr')
  lines=File.readlines(prefix+'.stdout',chomp:true)
  f=lines[0].split
  if r['fixture']=='numeric_leaf'
   raise 'numeric completion' unless lines[0]=="numeric leaf #{r['family']} #{r['count']} -> 4"
  else
   raise 'registered completion' unless f.take(4)==[r['fixture'],r['count'],'->',r['count']]
   if r['fixture']=='fanout'
    raise 'fanout protocol' unless f.size==4
   else
    w=Integer(r['workers']);n=Integer(f.fetch(5))
    raise 'worker report' unless f.size==6 && f[4]=='workers' && n.between?(w>1 ? 2 : 1,w)
   end
  end
  raise 'timing protocol' unless lines.size==3 && lines[1]=="bench_time_ns #{r['elapsed_ns']}" && lines[2]=="bench_peak_rss_bytes #{r['peak_rss_bytes']}" && Integer(r['elapsed_ns'])>0 && Integer(r['peak_rss_bytes'])>0
 end
 total+=rows.size
end
%w[input-and-compiler.sha256 programs.sha256 programs-candidate2.sha256 programs-candidate3.sha256 programs-candidate4.sha256].each do |name|
 File.foreach(source+'/'+name) do |line|
  digest,path=line.chomp.split(/\s+/,2)
  raise 'changed input/program' unless Digest::SHA256.file(path).hexdigest==digest
 end
end
%w[numeric_leaf fanout spawnwarm].product(%w[candidate candidate2 candidate3 candidate4]).each do |fixture,variant|
 raise 'caller object mismatch' unless File.binread("#{source}/objects/#{fixture}-baseline.o")==File.binread("#{source}/objects/#{fixture}-#{variant}.o")
end
smokes=Dir.glob(source+'/smokes/*.stderr')
raise 'wrong smoke count' unless smokes.size==80
smokes.each { |p| raise 'leak report mismatch' unless File.binread(p)==File.binread(source+'/expected-leaks') }
FileUtils.mkdir_p(target+'/drivers')
cohorts.each_key do |name|
 FileUtils.mkdir_p(target+'/'+name)
 %w[samples.tsv summary.tsv distributions.tsv].each { |f| FileUtils.cp(source+'/'+name+'/'+f,target+'/'+name+'/'+f) }
end
%w[candidate candidate2 candidate3 candidate4].each_with_index do |variant,i|
 dir=target+'/variants/'+variant;FileUtils.mkdir_p(dir)
 helper=i==0 ? 'candidate1-ready-publish.meh' : i==1 ? 'candidate2-coro_ready_publish.meh' : i==2 ? 'candidate3-coro_ready_publish.meh' : 'stdlib/runtime/coro_ready_publish.meh'
 FileUtils.cp(source+'/'+helper,dir+'/coro_ready_publish.meh')
 patch=''
 %w[coro.meh sched.meh].each do |file|
  original=source+'/original/'+file
  candidate=file=='coro.meh' || i==3 ? source+'/stdlib/runtime/'+file : source+'/candidate2-sched.meh'
  candidate=source+'/candidate3-sched.meh' if file=='sched.meh' && i==2
  out,err,status=Open3.capture3('diff','-U0','--label','a/stdlib/runtime/'+file,'--label','b/stdlib/runtime/'+file,original,candidate)
  raise err unless [0,1].include?(status.exitstatus)
  patch+=out
 end
 File.write(dir+'/runtime.patch',patch)
end
Dir.glob(source+'/*.rb').each do |p|
 next if File.basename(p).include?('check-safety')
 FileUtils.cp(p,target+'/drivers/'+File.basename(p))
end
Dir.glob(source+'/*.sh').each do |p|
 next if File.basename(p).include?('safety')
 FileUtils.cp(p,target+'/drivers/'+File.basename(p))
end
FileUtils.cp(source+'/PROOF-AND-GATES.txt',target+'/original-proof-and-gates.txt')
# Include raw streams, commands, source manifests and object disassembly-free logs.
files=Dir.glob(source+'/**/*',File::FNM_DOTMATCH).select do |p|
 next false unless File.file?(p)
 rel=p.delete_prefix(source+'/')
 next false if rel.match?(%r{\A(?:cache|stdlib|objects|original)/})
 base=File.basename(p)
 base.match?(/\.(?:stdout|stderr|log|sha256|meh)\z/) || base.match?(/validation|DONE\z/)
end
list='/tmp/park-publication-archive-files.txt'
File.write(list,files.map { |p| p.delete_prefix(source+'/') }.sort.join("\n")+"\n")
out,err,status=Open3.capture3('tar','-czf',target+'/evidence.tar.gz','-C',source,'-T',list)
raise err unless status.success?
FileUtils.rm(list)
File.write(target+'/verification.txt',"Reparsed #{total} ordinary observations in seven completed cohorts.\nVerified paired sample completeness, result protocols, worker reports, positive timing/RSS, empty ordinary stderr.\nVerified compiler/input/program hashes, twelve byte-identical caller comparisons and eighty zero-leak smoke reports.\nNo broader functional, sanitizer, fixpoint, installation or Linux checks were run for these rejected prototypes.\n")
puts "Archived #{total} observations and #{smokes.size} smokes"
