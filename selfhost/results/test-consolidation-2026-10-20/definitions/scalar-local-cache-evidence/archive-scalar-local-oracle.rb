require 'digest'
require 'fileutils'
require 'open3'
base='/tmp/meh-arm64-resume-20261020/bloat-review'
root='/Users/orb/src/meh'
out=base+'/scalar-local-oracle/evidence'
report=root+'/bench/selfhost/results/test-consolidation-2026-10-20'
raise 'evidence exists' if File.exist?(out)
FileUtils.mkdir_p(out)
%w[check.log check-v2.log].each{|n|FileUtils.cp(base+'/scalar-local-oracle/'+n,out)}
%w[compound.disassembly compound-identity-proof code.o build.log].each{|n|FileUtils.cp(base+'/zero-branches/predecessor-local-cache/'+n,out+'/predecessor-'+n)}
FileUtils.cp('/var/folders/5z/y3j28hyn6hv01p399x9lwmp00000gn/T/meh-darwin-arm64-bench.iOTYL4/local-scalar-local-cache-compoundCachedRHS.disassembly',out+'/candidate-compound.disassembly')
FileUtils.cp(base+'/zero-branches/focused-v2/check.log',out+'/candidate-failure.log')
files=%w[bench/darwin-arm64/local_scalar_local_cache.meh bench/darwin-arm64/runner/checks/08_numeric_codegen.sh]
files.each{|n|FileUtils.cp(root+'/'+n,out+'/'+File.basename(n))}
original,err,status=Open3.capture3('git','-C',root,'show','HEAD:bench/darwin-arm64/runner/checks/08_numeric_codegen.sh')
raise err unless status.success?
File.write(out+'/original-numeric-codegen.sh',original)
patch,err,status=Open3.capture3('git','-C',root,'diff','--','bench/darwin-arm64/runner/checks/08_numeric_codegen.sh')
raise err unless status.success?
File.write(out+'/oracle.patch',patch)
FileUtils.cp(__FILE__,out)
identities=[base+'/main-compact-rollback/selfhost/stages/third',base+'/addsub-compact/selfhost/stages/third',base+'/zero-branches/build/mehc',base+'/zero-branches/build/compiler.sha256','/tmp/meh-arm64-resume-20261019/arm64-addsub-immediates/broad-validation/controls/compiler.sh']
File.write(out+'/producers.sha256',identities.map{|p|"#{Digest::SHA256.file(p).hexdigest}  #{p}\n"}.join)
File.write(out+'/reproduce.sh', "#!/usr/bin/env bash\nset -euo pipefail\ncd #{root}\nMEH_VALIDATION_COMPILER=#{base}/main-compact-rollback/selfhost/stages/third MEHC=/tmp/meh-arm64-resume-20261019/arm64-addsub-immediates/broad-validation/controls/compiler.sh bash bench/darwin-arm64/run.sh check_scalar_local_cache\n")
entries=Dir.glob(out+'/**/*').select{|p|File.file?(p)}.sort
File.write(out+'/SHA256SUMS',entries.map{|p|"#{Digest::SHA256.file(p).hexdigest}  #{p.delete_prefix(out+'/')}\n"}.join)
raise 'archive failed' unless system('tar','-czf',report+'/scalar-local-cache-evidence.tar.gz','-C',out,'.')
check=base+'/scalar-local-oracle/archive-check'
FileUtils.mkdir_p(check)
raise 'extract failed' unless system('tar','-xzf',report+'/scalar-local-cache-evidence.tar.gz','-C',check)
Dir.chdir(check){raise 'verification failed' unless system('shasum','-a','256','-c','SHA256SUMS',out:base+'/scalar-local-oracle/archive-verification.log')}
FileUtils.cp(base+'/scalar-local-oracle/check-v2.log',report+'/scalar-local-cache-verification.log')
puts "Verified #{entries.size} scalar-local oracle evidence files"
