p=File.dirname(__FILE__)
%w[sched.meh coro_ready_publish.meh].each { |f| File.write(p+'/candidate2-'+f,File.read(p+'/stdlib/runtime/'+f)) }
sched=p+'/stdlib/runtime/sched.meh'
s=File.read(sched)
old=<<'MEH'
	limit = maximum
	if maximum > 1
	{
		workers = coroConfiguredWorkerTotal()
		// Do not hide a small global backlog in one worker's private batch.
		if workers > 1 and rawLoad64(schedGlobalCounts, offset) <= workers { limit = 1 }
	}
	for count < limit
MEH
raise 'missing old take limit' unless s.scan(old).size==1
s=s.sub(old,"\tfor count < maximum\n")
old=<<'MEH'
fn meh_sched_publish_global(worker:uint64, head:uint64, tail:uint64,
	count:int64, localPeak:int64)
{
MEH
new=<<'MEH'
fn meh_sched_publish_global(worker:uint64, head:uint64, tail:uint64,
	count:int64, localPeak:int64)
{
	schedPublishShard(schedGlobalShard(worker), head, tail, count, localPeak)
}

fn schedPublishShard(shard:int64, head:uint64, tail:uint64,
	count:int64, localPeak:int64)
{
MEH
raise 'missing publication wrapper' unless s.scan(old).size==1
s=s.sub(old,new)
old="\tshard = schedGlobalShard(worker)\n\toffset = shard * 8\n"
raise 'ambiguous shard calculation' unless s.scan(old).size==1
s=s.sub(old,"\toffset = shard * 8\n")
File.write(sched,s)
helper=p+'/stdlib/runtime/coro_ready_publish.meh'
s=File.read(helper)
s=s.sub("\tmove = count - keep\n","\tmove = count - keep\n\tfirstShard = schedGlobalShard(sched)\n")
old="\t\tmeh_sched_publish_global(sched, coro, coro, 1, count - i - 1)\n"
raise 'missing direct publication' unless s.scan(old).size==1
s=s.sub(old,"\t\t// Existing consumers probe every shard; keep this small batch dispersed.\n\t\tshard = (firstShard + i) % SchedGlobalShardCount\n\t\tschedPublishShard(shard, coro, coro, 1, count - i - 1)\n")
File.write(helper,s)
