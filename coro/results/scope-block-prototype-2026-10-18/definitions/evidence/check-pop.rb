require 'open3'
out=File.dirname(__FILE__)
compiler='/tmp/meh-codegen-overhaul/worker-start-gate/fixpoint/third'
helper=File.read(out+'/variants/candidate/coro_pool.meh')[/^fn coroPoolScopeRecordFree\(.*?^\}/m]
raise 'helper missing' unless helper
%w[native llvm].each do |backend|
%w[baseline safety_only candidate].each do |variant|
 source=File.read(out+"/variants/#{variant}/coro.meh")
 pop=source[/^fn coroScopePop\(.*?^\}/m]
 raise 'pop missing' unless pop
 constants=source.lines.select { |l| l.match?(/^const CoroScope\w+:/) }.join
 code=constants+"const probeRetainsBlock:bool = #{variant=='candidate'}\n"+"const probeSafePop:bool = #{variant!='baseline'}\n"+pop+"\n"+helper+"\n"+File.read(out+'/pop-unit.meh')
 %w[coroScopePop coroScopeCurrent coroScopeFrameGet coroScopeFrameSet coroScopeGroupWait coroScopeRecordReclaim coroPoolScopeRecordFree].each { |name| code=code.gsub(/\b#{name}\b/,name.sub(/^coro/,'probe')) }
 # Only the extracted implementations use the tracking free/join hooks.
 prefix,tail=code.split('mut probeCurrentFrame:',2)
 prefix=prefix.gsub(/\brawFree\(/,'probeFree(').gsub(/\bjoin\(/,'probeJoin(')
 code=prefix+'mut probeCurrentFrame:'+tail
 code=code.gsub(/^fn /,"@unsafe\nfn ")
 path=out+"/pop-#{variant}-#{backend}.meh"; File.write(path,code)
 stdout,stderr,status=Open3.capture3({'MEH_BACKEND'=>backend=='llvm' ? 'llvm' : nil,'MEH_CACHE_DIR'=>out+'/pop-cache','MEH_ARM64_PIPELINE'=>'neon','MEH_RUNTIME'=>nil,'MEH_RUNTIME_LIB'=>nil},'gtimeout','-k','5','180',compiler,'build',path,'--stdlib','/Users/orb/src/meh/stdlib','--runtime','full','--static-runtime','--static-stdlib','-Obalanced','--force','-o',out+"/pop-#{variant}-#{backend}")
 File.write(out+"/pop-#{variant}-#{backend}.build.log",stdout+stderr)
 raise "build failed #{stdout}#{stderr}" unless status.success?
 stdout,stderr,status=Open3.capture3({'MEH_LEAK'=>'1','MEHPROCS'=>'1'},'gtimeout','-k','5','30',out+"/pop-#{variant}-#{backend}")
 File.write(out+"/pop-#{variant}-#{backend}.stdout",stdout); File.write(out+"/pop-#{variant}-#{backend}.stderr",stderr)
 raise "run failed #{stdout}#{stderr}" unless status.success? && stderr=="meh leak report: 0 object(s) never freed (0 bytes total)\n"
 puts "#{backend} #{variant}: #{stdout}"; $stdout.flush
end
end
File.write(out+'/POP-DONE',"baseline invalid chains reproduced; candidate chain lifetime and final releases pass\n")
