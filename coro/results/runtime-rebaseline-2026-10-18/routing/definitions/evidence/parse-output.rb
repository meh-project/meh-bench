lines=File.readlines(ARGV.fetch(0),chomp:true)
family,count,workers,warm,share,take=ARGV.drop(1).map { |v| Integer(v) }
raise 'unexpected routing output' unless lines.size==5 && lines[0]=="numeric leaf #{family} #{count} -> 4" && lines[3]=="routing warm #{warm} share #{share} take #{take}"
elapsed=lines[1].match(/\Abench_time_ns ([1-9][0-9]*)\z/) or raise 'missing elapsed time'
rss=lines[2].match(/\Abench_peak_rss_bytes ([1-9][0-9]*)\z/) or raise 'missing peak RSS'
fields=lines[4].split
raise 'missing routing events' unless fields.shift=='routing_events' && fields.size==8
active={}; seen={}; maximum=0; starts=0; finishes=0
fields.each do |field|
 event=Integer(field)
 worker=event/2
 raise 'invalid worker identity' unless worker>=0 && worker<workers
 if event.even?
  raise 'overlapping tasks on one worker' if active[worker]
  active[worker]=true; seen[worker]=true; starts+=1
  maximum=[maximum,active.size].max
 else
  raise 'finish without start' unless active.delete(worker)
  finishes+=1
 end
end
raise 'unpaired events' unless active.empty? && starts==4 && finishes==4
puts [elapsed[1],rss[1],seen.size,maximum,fields.join(',')].join("\t")
