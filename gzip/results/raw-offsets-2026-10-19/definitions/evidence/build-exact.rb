require 'open3'
require 'digest'
root=File.dirname(__FILE__)
compiler=root+'/fixpoint/second'
abort 'compiler identity differs' unless Digest::SHA256.file(compiler).hexdigest=='bddea9b7cb189d4541603d128a353d2119062fc36957270d4172d8a59a15ddd2'
env=ENV.to_h.reject { |key,_| key.start_with?('MEH','BENCH_','GO') }
env['MEH_ARM64_PIPELINE']='neon'
env['MEH_CACHE_DIR']=root+'/cache-exact'
out,status=Open3.capture2e(env,'/opt/homebrew/bin/gtimeout','-k','5','180',compiler,'build',root+'/exact-fixture/exact-coroutine.meh','--stdlib',root+'/stdlib','--runtime','full','--static-runtime','--static-stdlib','-O2','--force','-o',root+'/exact-coroutine',unsetenv_others:true)
File.write(root+'/exact-coroutine.build.log',out)
abort out unless status.success?
puts 'Exact checker built with saved compiler, private stdlib, O2 NEON static full runtime'
