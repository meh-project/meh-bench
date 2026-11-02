require 'fileutils'
out=File.dirname(__FILE__)
def replace_once(path,old,new)
 s=File.read(path)
 raise "source structure changed: #{path}" unless s.scan(Regexp.new(Regexp.escape(old))).size==1
 File.write(path,s.sub(old,new))
end
sched=out+'/stdlib/runtime/sched.meh'
replace_once(sched,'fn schedWorkerPop(worker:uint64) uint64','fn schedWorkerTakeHead(worker:uint64) uint64')
replace_once(sched,"\tif schedStatsEnabled { schedStatsAdd(SchedStatsLocalDequeue, 1) }\n\tret coro\n}",<<'MEH'.rstrip)
	ret coro
}

fn schedWorkerPop(worker:uint64) uint64
{
	coro = schedWorkerTakeHead(worker)
	if coro != uint(0) and schedStatsEnabled { schedStatsAdd(SchedStatsLocalDequeue, 1) }
	ret coro
}
MEH
replace_once(sched,"\ttail = head\n\tcount = 1\n\tfor count < maximum",<<'MEH'.rstrip)
	tail = head
	count = 1
	limit = maximum
	if maximum > 1
	{
		workers = coroConfiguredWorkerTotal()
		// Do not hide a small global backlog in one worker's private batch.
		if workers > 1 and rawLoad64(schedGlobalCounts, offset) <= workers { limit = 1 }
	}
	for count < limit
MEH
coro=out+'/stdlib/runtime/coro.meh'
replace_once(coro,"\t\tif stateLocked { coroStateLockExit() }\n\t\tif action == 4",<<'MEH'.rstrip)
		if stateLocked { coroStateLockExit() }
		if action == 2 and !fastScoped and coroConfiguredWorkerTotal() > 1
		{
			ready = schedWorkerCount(rawLoadPtr(worker, 0))
			if ready > 1 and ready <= CoroSmallReadyLimit { coroWorkerPublishSmallReady(worker, ready) }
		}
		if action == 4
MEH
File.write(out+'/stdlib/runtime/coro_ready_publish.meh',<<'MEH')
@mod runtime

const CoroSmallReadyLimit:int64 = 16

// Called only on the scheduler stack after parking and releasing lifecycle
// and object locks. Local queue links remain exclusive to this worker.
fn coroWorkerPublishSmallReady(worker:uint64, count:int64)
{
	if worker == uint(0) or count < 2 or count > CoroSmallReadyLimit { ret }
	workers = coroConfiguredWorkerTotal()
	if workers <= 1 or coroBenchmarkWorkersDisabled or coroShareThreshold >= 9223372036854775807 { ret }
	if workers < 8 and count > workers * 2 { ret }
	if count < workers and coroIdleCount() == 0 { ret }
	if rawLoadPtr(worker, CoroWorkerDiscoveryGroupOffset) != uint(0) { ret }
	sched = rawLoadPtr(worker, 0)
	if sched == uint(0) or schedWorkerCount(sched) != count { ret }
	// Leave scope-owned and ID-free work on its established publication path.
	node = rawLoadPtr(sched, 0)
	for i = 0; i < count; i += 1
	{
		if node == uint(0) or coroIsScoped(node) or int(rawLoad64(node, CoroDescriptorIDOffset)) < 0 { ret }
		node = rawLoadPtr(node, CoroDescriptorScheduleNextOffset)
	}
	if node != uint(0) { ret }
	keep = (count - 1) / workers + 1
	move = count - keep
	for i = 0; i < move; i += 1
	{
		coro = schedWorkerTakeHead(sched)
		if coro == uint(0) { ret }
		meh_sched_publish_global(sched, coro, coro, 1, count - i - 1)
		schedStatsAdd(SchedStatsOrdinaryPublication, 1)
		coroSchedulerWake()
	}
}
MEH
