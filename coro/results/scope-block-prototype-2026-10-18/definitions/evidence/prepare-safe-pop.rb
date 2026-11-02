require 'fileutils'
out=File.dirname(__FILE__)
FileUtils.mkdir_p(out+'/variants/safety_only')
s=File.read(out+'/variants/baseline/coro.meh')
old=<<'MEH'
		next = rawLoadPtr(block, 0)
		rawFree(block)
		block = next
	}
	coroScopeGroupWait(group)
MEH
new=<<'MEH'
		next = rawLoadPtr(block, 0)
		// Later joins can suspend and owner cancellation walks this chain.
		// Unlink the completed block before returning it to the allocator.
		rawStorePtr(frame, CoroScopeFirstBlockOffset, next)
		rawFree(block)
		block = next
	}
	rawStorePtr(frame, CoroScopeLastBlockOffset, 0)
	rawStore64(frame, CoroScopeTrackedCountOffset, 0)
	coroScopeGroupWait(group)
MEH
raise 'pop anchor changed' unless s.scan(old).size==1
File.write(out+'/variants/safety_only/coro.meh',s.sub(old,new))
FileUtils.cp(out+'/variants/baseline/coro_pool.meh',out+'/variants/safety_only/coro_pool.meh')
