require 'open3'
require 'csv'
out=File.dirname(__FILE__)
raise 'build checks incomplete' unless File.size?(out+'/BUILD-DONE')
Dir.mkdir(out+'/controls51')
keys=%w[sample fixture count family workers variant elapsed_ns peak_rss_bytes]
CSV.open(out+'/controls51/samples.tsv','w',col_sep:"\t") do |csv|
 csv << keys
 (1..51).each do |sample|
  %w[fanout spawnwarm].each do |fixture|
   counts=fixture=='numeric_leaf' ? [16000000] : [1000,10000,100000]
   families=fixture=='numeric_leaf' ? [0,1] : [0]
   counts.product(families,[1,2,4,10]).each do |count,family,workers|
    selected = fixture=='fanout' ? count==100000 && workers==2 : (count==1000 && workers==4) || (count==10000 && workers==4) || (count==100000 && workers==1)
    next unless selected
    variants=%w[baseline candidate control_a control_b].rotate((sample-1)%4)
    variants.each do |variant|
     prefix="#{out}/controls51/#{sample}-#{fixture}-#{count}-#{family}-#{workers}-#{variant}"
     env={'MEHPROCS'=>workers.to_s,'BENCH_COUNT'=>count.to_s,'BENCH_TASKS'=>count.to_s,'BENCH_FAMILY'=>family.to_s}
     %w[MEH_RUNTIME MEH_RUNTIME_LIB MEH_LEAK MEH_CORO_STATS MEH_CORO_TIMING_RATE MEH_PROFILE_OUTPUT MEH_CORO_TRACE_OUTPUT MEH_CORO_SECRECY MEH_ARENA MEH_ARENA_SIZE MEH_STACK_SIZE MEH_STACK_LIMIT].each { |k| env[k]=nil }
     binary_variant=variant.start_with?('control_') ? 'baseline' : variant
     stdout,stderr,status=Open3.capture3(env,'gtimeout','-k','5','60',"#{out}/builds/#{fixture}-#{binary_variant}")
     File.write(prefix+'.stdout',stdout); File.write(prefix+'.stderr',stderr)
     raise "benchmark failed #{prefix}" unless status.success? && stderr.empty?
     lines=stdout.lines.map(&:strip)
     if fixture=='numeric_leaf'
      raise 'incorrect numeric result' unless lines[0]=="numeric leaf #{family} #{count} -> 4"
     else
      f=lines[0].split
      raise 'incorrect registered completion' unless f.take(4)==[fixture,count.to_s,'->',count.to_s]
      raise 'bad fanout fields' if fixture=='fanout' && f.size!=4
      if fixture=='spawnwarm'
       observed=Integer(f.fetch(5))
       raise 'bad worker observation' unless f.size==6 && f[4]=='workers' && observed.between?(workers>1 ? 2 : 1,workers)
      end
     end
     raise 'invalid benchmark protocol' unless lines.size==3 && lines[1].match?(/\Abench_time_ns [1-9][0-9]*\z/) && lines[2].match?(/\Abench_peak_rss_bytes [1-9][0-9]*\z/)
     csv << [sample,fixture,count,family,workers,variant,lines[1].split.last,lines[2].split.last]
     csv.flush
    end
   end
  end
  puts "pilot round #{sample} complete"; $stdout.flush
 end
end
raise 'program hashes changed' unless system('shasum','-a','256','-c',out+'/programs.sha256',out:out+'/controls51/program-validation')
File.write(out+'/controls51/DONE',"complete\n")
