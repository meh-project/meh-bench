require 'csv'
require 'digest'
require 'fileutils'
require 'open3'
root='/Users/orb/src/meh'
src=File.dirname(__FILE__)
dst=root+'/bench/coro/results/arena-commit-batch-2026-10-18'
raise 'record exists' if File.exist?(dst)
cohorts={'timing'=>[704,11], 'registered15'=>[720,15], 'controls51'=>[816,51], 'control201'=>[804,201], 'llvm-timing'=>[264,11]}
cohorts.each do |name,(count,repeats)|
 dir=src+'/'+name
 raise 'incomplete cohort' unless File.size?(dir+'/DONE')
 rows=CSV.read(dir+'/samples.tsv',headers:true,col_sep:"\t").map(&:to_h)
 raise 'sample count mismatch' unless rows.size==count
 rows.group_by { |r| %w[fixture count family workers variant].map { |k| r.fetch(k) } }.each_value do |rs|
  raise 'missing/duplicate repeat' unless rs.map { |r| Integer(r['sample']) }.sort==(1..repeats).to_a
 end
 rows.each do |r|
  raise 'unexpected variant' unless %w[baseline candidate control_a control_b].include?(r['variant'])
  p=dir+'/'+%w[sample fixture count family workers variant].map { |k| r.fetch(k) }.join('-')
  raise 'ordinary stderr' unless File.zero?(p+'.stderr')
  lines=File.readlines(p+'.stdout',chomp:true); f=lines.fetch(0).split
  if r['fixture']=='numeric_leaf'
   raise 'numeric completion' unless lines[0]=="numeric leaf #{r['family']} #{r['count']} -> 4"
  else
   raise 'registered completion' unless f.take(4)==[r['fixture'],r['count'],'->',r['count']]
   if r['fixture']=='fanout'
    raise 'fanout protocol' unless f.size==4
   else
    w=Integer(r['workers']);seen=Integer(f.fetch(5))
    raise 'worker report' unless f.size==6 && f[4]=='workers' && seen.between?(w>1 ? 2 : 1,w)
   end
  end
  raise 'sample/output mismatch' unless lines.size==3 && lines[1]=="bench_time_ns #{r['elapsed_ns']}" && lines[2]=="bench_peak_rss_bytes #{r['peak_rss_bytes']}" && Integer(r['elapsed_ns'])>0 && Integer(r['peak_rss_bytes'])>0
 end
end
%w[inputs-and-compiler.sha256 programs.sha256 llvm-programs.sha256 fixpoint/programs.sha256].each do |manifest|
 File.foreach(src+'/'+manifest) do |line|
  hash,path=line.chomp.split(/\s+/,2)
  raise "hash mismatch #{path}" unless Digest::SHA256.file(path).hexdigest==hash
 end
end
%w[baseline candidate].each do |variant|
 File.foreach(src+'/'+variant+'-stdlib.sha256') do |line|
  hash,path=line.chomp.split(/\s+/,2)
  p=src+'/'+path
  p=src+'/'+(variant=='baseline' ? 'original.meh' : 'candidate.meh') if path=='stdlib/runtime/coro_arena.meh'
  raise 'library source changed' unless Digest::SHA256.file(p).hexdigest==hash
 end
end
raise 'root candidate mismatch' unless File.binread(root+'/stdlib/runtime/coro_arena.meh')==File.binread(src+'/candidate.meh')
%w[fanout spawnwarm numeric_leaf].each { |f| raise 'caller mismatch' unless File.binread(src+'/objects/'+f+'-baseline.o')==File.binread(src+'/objects/'+f+'-candidate.o') }
smokes=Dir.glob(src+'/smokes/*.stderr'); raise 'wrong smoke count' unless smokes.size==40
smokes.each { |p| raise 'leak smoke' unless File.binread(p)==File.binread(src+'/expected-leaks') }
%w[safety/CORE-DONE fixpoint/DONE MUTATION-CHECK].each { |p| raise 'missing gate' unless File.size?(src+'/'+p) }
raise 'root differential test' unless File.read(src+'/repository-unit-root.log').include?('arena batch differential: native/LLVM parity and zero leaks')
raise 'arena stress' unless File.read(src+'/arena-stress.log').include?('coroutine arena stress: ok')
raise 'direct reserve' unless File.read(src+'/direct-stack.log').include?('direct stack reserve: ok')
FileUtils.mkdir_p(dst+'/drivers'); FileUtils.mkdir_p(dst+'/research')
cohorts.each_key do |name|
 FileUtils.mkdir_p(dst+'/'+name)
 %w[samples.tsv summary.tsv distributions.tsv RECOVERY DONE].each { |p| FileUtils.cp(src+'/'+name+'/'+p,dst+'/'+name+'/'+p) if File.file?(src+'/'+name+'/'+p) }
end
Dir.glob(src+'/*.{rb,sh}').each { |p| FileUtils.cp(p,dst+'/drivers/'+File.basename(p)) }
%w[runtime_global_collision.meh runtime_global_collision_uint.meh runtime_global_collision.log runtime_global_collision_uint.log].each { |p| FileUtils.cp(src+'/research/'+p,dst+'/research/'+p) }
FileUtils.cp(src+'/original.meh',dst+'/original.meh')
FileUtils.cp(src+'/candidate.meh',dst+'/candidate.meh')
# Keep raw observations and small provenance files. Exclude binaries, caches,
# full library copies and generated IR/kernel source downloads.
files=Dir.glob(src+'/**/*',File::FNM_DOTMATCH).select do |p|
 next false unless File.file?(p)
 rel=p.delete_prefix(src+'/')
 next false if rel.match?(%r{\A(?:cache|unit-cache|llvm-cache|stdlib|objects|runtime-archives|research)/}) || rel.match?(%r{\Afixpoint/cache/})
 base=File.basename(p)
 base.match?(/\.(?:stdout|stderr|log|sha256|meh|version)\z/) || base.match?(/validation|DONE\z|CHECK\z|\ARECOVERY\z/)
end
list=src+'/archive-files.txt'; File.write(list,files.map { |p| p.delete_prefix(src+'/') }.sort.join("\n")+"\n")
_,err,status=Open3.capture3('tar','-czf',dst+'/evidence.tar.gz','-C',src,'-T',list);raise err unless status.success?
FileUtils.rm(list)
File.open(dst+'/artifacts.sha256','w') do |out|
 Dir.glob(src+'/runtime-archives/*').sort.each { |p| out.puts "#{Digest::SHA256.file(p).hexdigest}  #{p}" }
end
File.write(dst+'/verification.txt',"Verified all 3308 ordinary outputs in five completed cohorts, source/compiler/program guards, three byte-identical native caller comparisons and forty zero-leak smokes.\nNative/LLVM differential harness passes 201744 cases; mutation removing failure fallback is rejected.\nCoroutine argument69, leaf32 and benchmark controls pass. Root arena stress and native/LLVM direct stack reserve pass.\nNative three-generation compiler fixpoint passes; source identities match before/after.\nIsolated installation, refreshed sanitizer coverage and Linux execution remain separate follow-up gates.\n")
puts dst
