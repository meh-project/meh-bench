p=File.dirname(__FILE__)
%w[sched.meh coro_ready_publish.meh].each { |f| File.write(p+'/candidate3-'+f,File.read(p+'/stdlib/runtime/'+f)) }
File.write(p+'/stdlib/runtime/sched.meh',File.read(p+'/candidate2-sched.meh'))
s=File.read(p+'/candidate2-coro_ready_publish.meh')
raise 'missing ready limit' unless s.scan('const CoroSmallReadyLimit:int64 = 16').size==1
File.write(p+'/stdlib/runtime/coro_ready_publish.meh',s.sub('const CoroSmallReadyLimit:int64 = 16','const CoroSmallReadyLimit:int64 = 4'))
