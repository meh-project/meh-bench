require 'csv';require 'digest';require 'fileutils';require 'json';require 'open3';require 'tmpdir'
root='/Users/orb/src/meh';base=File.expand_path(__dir__);out=base+'/validation'
raise 'already exists' if File.exist?(out)
FileUtils.mkdir_p(out);FileUtils.cp_r(root+'/stdlib',out+'/stdlib')
# Only this temporary path alias lives in /private/tmp. All payload/evidence
# remains in the bounded persistent work folder. Its lexical workspace root
# must be separate from the repository's topmost mehkfile.
alias_dir=Dir.mktmpdir('meh-runtime-inputs-', '/private/tmp')
workspace=alias_dir+'/workspace';File.symlink(out,workspace)
File.write(out+'/alias-path.txt',workspace+"\n")
File.write(out+'/mehkfile',"// Isolated workspace-root marker for plain-file builds.\n")
File.write(out+'/main.meh',"@inc runtime\nfn main() { println(runtime.RuntimeInputProbe()) }\n")
probe=out+'/stdlib/runtime/input_probe.meh'
File.write(probe,"@mod runtime\nfn RuntimeInputProbe() int64 { ret 17 }\n")
compiler=base+'/mehc'
env={'MEH_CACHE_DIR'=>workspace+'/cache','TMPDIR'=>base+'/tmp','MEHPROCS'=>'1','MEH_LLVM_SHARDS'=>'1','MEH_ARM64_PIPELINE'=>'neon','MEH_BACKEND'=>nil,'MEH_BACKEND_OBJECT_ONLY'=>nil,'MEH_RUNTIME_CACHE_CEILING'=>nil,'MEH_PROFILE'=>nil,'MEH_LEAK'=>nil,'MEH_MEMORY_STATS'=>nil,'MEH_TRACE_PHASES'=>'1','MEH_MODULE_CACHE'=>workspace+'/modules'}
File.write(out+'/inputs.sha256',[__FILE__,compiler].map{|p|Digest::SHA256.file(p).hexdigest+'  '+p+"\n"}.join)
args=['gtimeout','-k','5','120',compiler,'build',workspace+'/main.meh','--stdlib',workspace+'/stdlib','--runtime','full','--static-runtime','--static-stdlib','-Obalanced','--cpu','generic','--force','-o',workspace+'/program']
results=[]
build=lambda do |state,expected,frontend,ir,success=true|
 size,err,status=Open3.capture3('du','-sk',root+'/.bench-work');raise err unless status.success?
 raise 'work budget' unless size.split.first.to_i*1024+65_000_000<3_000_000_000
 stdout,stderr,status=Open3.capture3(env,*args,chdir:root)
 File.write(out+'/'+state+'.build.stdout',stdout);File.write(out+'/'+state+'.build.stderr',stderr)
 raise state+' build status' unless status.success? == success
 actual_frontend=stderr.match?(/meh_runtime_static\.meh (?:source-load|analyse)/) || stdout.match?(/meh_runtime_static\.meh (?:source-load|analyse)/)
 actual_ir=(stdout+stderr).include?('libmeh_runtime.a: generating LLVM IR')
 if success
  so,se,rc=Open3.capture3(env,'gtimeout','-k','2','10',workspace+'/program')
  File.write(out+'/'+state+'.stdout',so);File.write(out+'/'+state+'.stderr',se)
  raise state+' output' unless rc.success? && se.empty? && so==expected.to_s+"\n"
 end
 raise state+' frontend' unless actual_frontend==frontend
 raise state+' IR' unless actual_ir==ir
 records=Dir.glob(out+'/cache/runtime-static/*/inputs.json')
 raise 'expected one metadata record' if success && records.size!=1
 FileUtils.cp(records.first,out+'/'+state+'.inputs.json') if records.size==1
 results << [state,success,expected,actual_frontend,actual_ir]
 CSV.open(out+'/results.tsv','w',col_sep:"\t"){|f|f << %w[state success expected_stdout runtime_frontend runtime_ir];results.each{|r|f<<r}}
 puts state+': pass'
end
begin
 build.call('cold',17,true,true)
 build.call('warm',17,false,false)
 File.write(probe,File.read(probe).sub('ret 17','ret 23'))
 build.call('edited-source',23,true,true)
 File.write(out+'/stdlib/runtime/input_added.meh',"@mod runtime\nfn RuntimeInputAdded() int64 { ret 29 }\n")
 File.write(out+'/main.meh',"@inc runtime\nfn main() { println(runtime.RuntimeInputAdded()) }\n")
 build.call('added-source',29,true,true)
 File.unlink(out+'/stdlib/runtime/input_added.meh')
 File.write(out+'/main.meh',"@inc runtime\nfn main() { println(runtime.RuntimeInputProbe()) }\n")
 build.call('removed-source',23,true,true)
 metadata=Dir.glob(out+'/cache/runtime-static/*/inputs.json').fetch(0)
 File.write(metadata,'{"')
 build.call('malformed-metadata',23,true,false)
 build.call('recovered-metadata',23,false,false)
 header=File.dirname(metadata)+'/meh_runtime.h';original_header=File.read(header)
 File.write(header,"damaged cache header\n")
 build.call('damaged-header',23,true,true)
 raise 'header not restored' unless File.read(header)==original_header
 asm=out+'/stdlib/runtime/asm/context_darwin_arm64.s';original_asm=File.read(asm)
 File.write(out+'/original-context.s',original_asm)
 sealed=File.read(metadata)
 File.write(asm,original_asm+"\n.this_is_invalid_arm64\n")
 build.call('failed-runtime',nil,true,true,false)
 raise 'failed build published metadata' unless File.read(metadata)==sealed
 File.write(asm,original_asm+"\n// Recovered assembly input.\n")
 build.call('recovered-runtime',23,true,true)
 FileUtils.mkdir_p(out+'/stdlib/input_shadow')
 File.write(out+'/stdlib/input_shadow/input_shadow.meh',"@mod input_shadow\nfn InputShadowValue() int64 { ret 31 }\n")
 File.write(probe,"@mod runtime\n@dot input_shadow\nfn RuntimeInputProbe() int64 { ret InputShadowValue() }\n")
 build.call('before-shadow',31,true,true)
 File.write(out+'/input_shadow.meh',"@mod input_shadow\nfn InputShadowValue() int64 { ret 37 }\n")
 build.call('new-shadow',37,true,true)
 build.call('warm-shadow',37,false,false)
 File.unlink(out+'/input_shadow.meh')
 build.call('removed-shadow',31,true,true)
 File.readlines(out+'/inputs.sha256').each{|l|h,p=l.chomp.split('  ',2);raise p unless Digest::SHA256.file(p).hexdigest==h}
 File.write(out+'/DONE',"Input invalidation, negative resolution probes, metadata/header recovery and failed-build publication controls pass.\n")
ensure
 File.unlink(workspace) if File.symlink?(workspace)
 Dir.rmdir(alias_dir) if File.directory?(alias_dir)
end
