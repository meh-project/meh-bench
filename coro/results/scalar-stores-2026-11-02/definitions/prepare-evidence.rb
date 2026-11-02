require 'digest'
require 'open3'
work=File.expand_path('.bench-work/coro-scalar-stores')
files=Dir["#{work}/source/{mehc,stdlib}/**/*"].select{|p|File.file?(p)}
files+=Dir['bench/coro/meh/*.meh','tests/toolchain/fixtures/**/*','tests/toolchain/*test.sh','tests/concurrency/*','tests/security/native_relocation_test.sh'].select{|p|File.file?(p)}
files+=%w[mehc/arm64_dead_scalar_stores.meh mehc/arm64_machine_locals.meh mehc/arm64_machine_rewrite.meh]
File.write("#{work}/sources.sha256", files.sort.map{|p|"#{Digest::SHA256.file(p).hexdigest}  #{File.expand_path(p)}\n"}.join)
compilers=[File.expand_path('.bench-work/coro-call-contract/fixpoint/third'),"#{work}/fixpoint/third"]
File.write("#{work}/compilers.sha256", compilers.map{|p|"#{Digest::SHA256.file(p).hexdigest}  #{p}\n"}.join)
binaries=%w[control candidate llvm].flat_map{|v|%w[pingpong select fanout spawnlocal].map{|n|"#{work}/bin/#{v}-#{n}"}}
File.write("#{work}/binaries.sha256",binaries.map{|p|"#{Digest::SHA256.file(p).hexdigest}  #{p}\n"}.join)
patch,status=Open3.capture2('git','diff','--','mehc','tests/toolchain')
abort 'git diff failed' unless status.success?
%w[mehc/arm64_dead_scalar_stores.meh tests/toolchain/fixtures/arm64_dead_scalar_stores_unit.meh].each do |p|
 text,status=Open3.capture2('git','diff','--no-index','--','/dev/null',p)
 abort "diff failed #{p}" unless status.exitstatus==1
 patch+=text
end
File.write("#{work}/candidate.patch",patch)
