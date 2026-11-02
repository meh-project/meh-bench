require 'open3'
out=File.dirname(__FILE__)
raise 'builds incomplete' unless File.size?(out+'/BUILD-DONE')
[1,4].product(%w[baseline candidate]).each do |workers,variant|
 env={'MEHPROCS'=>workers.to_s,'BENCH_TASKS'=>'10000','MEH_MEMORY_STATS'=>'1','MEH_CORO_STATS'=>'1','MEH_LEAK'=>nil}
 stdout,stderr,status=Open3.capture3(env,'gtimeout','-k','5','60',out+"/builds/spawnwarm-#{variant}")
 prefix=out+"/counter-#{workers}-#{variant}"
 File.write(prefix+'.stdout',stdout); File.write(prefix+'.stderr',stderr)
 raise "failed #{prefix}: #{stdout}#{stderr}" unless status.success? && stdout.lines.first.match?(/\Aspawnwarm 10000 -> 10000 workers /)
 puts "#{workers} #{variant}: #{stderr.lines.find { |l| l.start_with?('meh memory stats:') }}"
end
File.write(out+'/COUNTERS-DONE',"four diagnostic spawnwarm counter runs passed\n")
