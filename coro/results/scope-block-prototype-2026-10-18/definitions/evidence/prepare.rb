require 'fileutils'
out=File.dirname(__FILE__)
FileUtils.cp_r('/Users/orb/src/meh/stdlib',out+'/stdlib')
%w[baseline candidate].each { |v| FileUtils.mkdir_p(out+'/variants/'+v) }
%w[coro.meh coro_pool.meh].each { |f| FileUtils.cp(out+'/stdlib/runtime/'+f,out+'/variants/baseline/'+f) }
p=out+'/stdlib/runtime/coro.meh'
s=File.read(p)
old=<<'MEH'
	frame = coroPoolScopeRecordTake(pool)
	if frame == uint(0) { frame = rawAlloc(CoroScopeRecordSize) }
	rawStorePtr(frame, CoroScopePreviousOffset, previous)
	rawStorePtr(frame, CoroScopeFirstBlockOffset, 0)
	rawStorePtr(frame, CoroScopeLastBlockOffset, 0)
MEH
new=<<'MEH'
	frame = coroPoolScopeRecordTake(pool)
	block:uint64 = 0
	if frame == uint(0) { frame = rawAlloc(CoroScopeRecordSize) }
	else { block = rawLoadPtr(frame, CoroScopeFirstBlockOffset) }
	rawStorePtr(frame, CoroScopePreviousOffset, previous)
	rawStorePtr(frame, CoroScopeFirstBlockOffset, block)
	rawStorePtr(frame, CoroScopeLastBlockOffset, block)
MEH
raise 'push anchor changed' unless s.scan(old).size==1
s=s.sub(old,new)
old=<<'MEH'
	if record != uint(0) and !coroPoolScopeRecordPut(pool, record)
	{
		rawFree(record)
	}
MEH
new=old.sub('rawFree(record)','coroPoolScopeRecordFree(record)')
raise 'record release anchor changed' unless s.scan(old).size==1
s=s.sub(old,new)
old=<<'MEH'
		next = rawLoadPtr(block, 0)
		rawFree(block)
		block = next
	}
	coroScopeGroupWait(group)
MEH
new=<<'MEH'
		block = rawLoadPtr(block, 0)
	}
	// Joining can suspend. Keep the entire chain valid for owner cancellation
	// until every join has returned, then retain one empty block for reuse.
	first = rawLoadPtr(frame, CoroScopeFirstBlockOffset)
	if first != uint(0)
	{
		block = rawLoadPtr(first, 0)
		for block != uint(0)
		{
			next = rawLoadPtr(block, 0)
			rawFree(block)
			block = next
		}
		rawStorePtr(first, 0, 0)
		rawStore64(first, 8, 0)
	}
	rawStorePtr(frame, CoroScopeLastBlockOffset, first)
	rawStore64(frame, CoroScopeTrackedCountOffset, 0)
	coroScopeGroupWait(group)
MEH
raise 'pop anchor changed' unless s.scan(old).size==1
s=s.sub(old,new)
File.write(p,s)
p=out+'/stdlib/runtime/coro_pool.meh';s=File.read(p)
helper=<<'MEH'
// A cached scope may retain one empty tracking block. The record and its
// block chain have a single owner when the cache rejects or drains them.
fn coroPoolScopeRecordFree(record:uint64)
{
	block = rawLoadPtr(record, CoroScopeFirstBlockOffset)
	for block != uint(0)
	{
		next = rawLoadPtr(block, 0)
		rawFree(block)
		block = next
	}
	rawFree(record)
}

MEH
raise 'pool anchor changed' unless s.scan('fn coroPoolScopeRecordRelease(state:uint64)').size==1
s=s.sub('fn coroPoolScopeRecordRelease(state:uint64)',helper+'fn coroPoolScopeRecordRelease(state:uint64)')
old="\t\tnext = rawLoadPtr(record, CoroScopeRecordCacheNextOffset)\n\t\trawFree(record)"
raise 'pool free anchor changed' unless s.scan(old).size==1
s=s.sub(old,old.sub('rawFree(record)','coroPoolScopeRecordFree(record)'))
File.write(p,s)
%w[coro.meh coro_pool.meh].each { |f| FileUtils.cp(out+'/stdlib/runtime/'+f,out+'/variants/candidate/'+f) }
