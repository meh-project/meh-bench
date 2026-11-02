require 'csv'
base=File.expand_path(__dir__)
raise 'resource runs incomplete' unless File.file?(base+'/memory/DONE')
CSV.open(File.join(__dir__,'phase-memory-by-target.tsv'),'w',col_sep:"\t") do |out|
 out << %w[builder target phase samples first_root_rss_bytes last_root_rss_bytes sampled_root_max_bytes sampled_tree_max_bytes]
 %w[baseline candidate].each do |role|
  cell=base+'/memory/'+role
  pid=File.read(cell+'/compiler.pid').strip
  samples=CSV.read(cell+'/rss.tsv',headers:true,col_sep:"\t")
  roots=CSV.read(cell+'/processes.tsv',headers:true,col_sep:"\t").select{|r|r['pid']==pid}
  raise 'RSS/timestamp inventory' unless roots.size==samples.size && roots.size>100
  offsets=roots.zip(samples).map do |r,s|
   raise 'root RSS mismatch' unless r['rss_bytes']==s['root_rss_bytes']
   Integer(r['unix_ns'])-Integer(s['elapsed_ns'])
  end
  raise 'sample clock relation changed' unless offsets.uniq.size==1
  pending={}
  intervals=[]
  File.foreach(cell+'/build.stderr') do |line|
   next unless line.start_with?('MEH_PHASE ')
   match=line.match(/^MEH_PHASE (BEGIN|END) (\d+)ms (?:(\d+)ms (ok|failed) )?(\S+) (\S+)\s*$/) || raise('phase format')
   action,time,duration,status,target,phase=match.captures
   key=[target,phase]
   if action=='BEGIN'
    raise 'phase already open' if pending.key?(key)
    pending[key]=Integer(time)*1_000_000
   else
    start=pending.delete(key) || raise('unmatched phase end')
    finish=Integer(time)*1_000_000
    raise 'failed or negative phase' unless status=='ok' && finish>=start && Integer(duration)>=0
    label=target.end_with?('/meh_runtime_static.meh') || target.end_with?('/libmeh_runtime.a') ? 'runtime-static' : (target.end_with?('/mehkfile') ? 'mehkfile' : 'compiler')
    intervals << [start,finish,label,phase]
   end
  end
  raise 'unclosed phases' unless pending.empty?
  groups=roots.zip(samples).group_by do |root,sample|
   stamp=Integer(root['unix_ns'])
   active=intervals.select{|a,z,_,_|a<=stamp && stamp<z}.max_by{|a,z,_,_|a}
   active ? active[2..3] : ['compiler','unattributed']
  end
  raise 'sample conservation' unless groups.values.sum(&:size)==samples.size
  groups.sort.each do |key,rows|
   rss=rows.map{|r,s|Integer(s['root_rss_bytes'])}
   tree=rows.map{|r,s|Integer(s['tree_rss_bytes'])}
   out << [role,*key,rows.size,rss.first,rss.last,rss.max,tree.max]
  end
 end
end
puts File.read(File.join(__dir__,'phase-memory-by-target.tsv'))
