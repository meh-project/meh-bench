require 'fileutils'
require 'digest'
root='/Users/orb/src/meh'
work='/tmp/meh-codegen-overhaul/coro-loop-cache'
out=work+'/numeric-routing-diagnostic'
Dir.mkdir(out)
FileUtils.cp_r(root+'/stdlib',out+'/stdlib')
def replace_once(path,old,new)
 source=File.read(path)
 raise "source structure changed: #{path}" unless source.scan(Regexp.new(Regexp.escape(old))).size==1
 File.write(path,source.sub(old,new))
end
sched=out+'/stdlib/runtime/sched.meh'
replace_once(sched,'const SchedWorkerTakeBatch:int64 = 256',"const SchedWorkerTakeBatch:int64 = 256\nmut coroDiagnosticTakeBatch:int64 = 256")
replace_once(sched,'_ = meh_sched_take_global(worker, SchedWorkerTakeBatch)','_ = meh_sched_take_global(worker, coroDiagnosticTakeBatch)')
coro=out+'/stdlib/runtime/coro.meh'
replace_once(coro,"fn coroSchedulerConfig(out:uint64)\n{",<<'MEH'.rstrip)
fn coroSchedulerConfig(out:uint64)
{
	// Diagnostic-only: configure once before native workers are created.
	coroDiagnosticTakeBatch = envint("MEH_DIAGNOSTIC_TAKE_BATCH", SchedWorkerTakeBatch)
	if coroDiagnosticTakeBatch < 1 or coroDiagnosticTakeBatch > SchedWorkerTakeBatch
	{
		eprintln("diagnostic take batch must be 1..256")
		exit(2)
	}
MEH
replace_once(coro,"\tcoroShareThreshold = SchedWorkerTakeBatch\n",<<'MEH')
	// Diagnostic-only: keep descriptor registration and publication locking.
	threshold = envint("MEH_DIAGNOSTIC_SHARE_THRESHOLD", SchedWorkerTakeBatch)
	if threshold < 2 or threshold > 1024
	{
		eprintln("diagnostic share threshold must be 2..1024")
		exit(2)
	}
	coroShareThreshold = threshold
MEH
s=File.read(root+'/bench/coro/meh/numeric_leaf.meh')
s=s.sub("@inc os\n","@inc os\n@inc benchmark\n")
s=s.sub("fn NumericLeafWorker(family:int64, count:int64, done:chan[int64])\n{", "fn NumericLeafWorker(family:int64, count:int64, done:chan[int64], events:chan[int64])\n{\n\tworker = benchmark.CoroWorkerIdentity()\n\tevents <- worker * 2")
s=s.sub("\tdone <- 1\n", "\tevents <- worker * 2 + 1\n\tdone <- 1\n")
s=s.sub("\tdone = new(chan[int64], 4)\n",<<'MEH')
	done = new(chan[int64], 4)
	events = new(chan[int64], 8)
	warm = os.Envint("BENCH_WARM_POOL", 0)
	if warm != 0 and warm != 1 { exit(5) }
	if warm == 1 and benchmark.CoroPoolStart() < 0 { exit(6) }
	previous = benchmark.CoroForcePublication()
MEH
raise 'worker call count changed' unless s.scan('NumericLeafWorker(family, count, done)').size==4
s=s.gsub('NumericLeafWorker(family, count, done)','NumericLeafWorker(family, count, done, events)')
s=s.sub("\telapsed = nano() - started\n",<<'MEH')
	elapsed = nano() - started
	benchmark.CoroRestorePublication(previous)
	observed = new([]int64)
	for i = 0; i < 8; i += 1 { append(observed, <-events) }
	close(events); free(events)
MEH
s=s.sub("\tprintln(\"bench_peak_rss_bytes {}\", os.PeakRSS())\n",<<'MEH')
	println("bench_peak_rss_bytes {}", os.PeakRSS())
	println("routing warm {} share {} take {}", warm, os.Envint("MEH_DIAGNOSTIC_SHARE_THRESHOLD", 256), os.Envint("MEH_DIAGNOSTIC_TAKE_BATCH", 256))
	println("routing_events {} {} {} {} {} {} {} {}", observed[0], observed[1], observed[2], observed[3], observed[4], observed[5], observed[6], observed[7])
MEH
File.write(out+'/routing.meh',s)
File.open(out+'/sources.sha256','w') do |f|
 Dir.glob(out+'/**/*.{meh,c,h,s,ll}').sort.each { |p| f.puts "#{Digest::SHA256.file(p).hexdigest}  #{p}" }
end
puts "Prepared isolated routing diagnostic: #{out}"
