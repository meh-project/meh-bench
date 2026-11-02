require 'digest'
require 'fileutils'
require 'find'
require 'open3'
base='/tmp/meh-arm64-resume-20261020/bloat-review'
source=base+'/performance-fixed-path-real'
root='/Users/orb/src/meh'
report=root+'/bench/selfhost/results/test-consolidation-2026-10-20'
evidence=base+'/performance-fixed-path-evidence'
raise 'real/baseline gates incomplete or archive exists' unless File.file?(source+'/DONE')&&File.file?(base+'/performance-harness-baseline/DONE')&&!File.exist?(evidence)
FileUtils.mkdir_p(evidence)
omitted=[]
Find.find(source) do |file|
 next if File.symlink?(file)
 if File.directory?(file)
  Find.prune if %w[cache caches build-cache].include?(File.basename(file))
  next
 end
 next unless File.file?(file)
 relative=file.delete_prefix(source+'/')
 if File.basename(file)=='program'||relative =~ %r{\Aprogrammes/compilers/(?:candidate|baseline)\z}
  omitted<<[relative,File.size(file),Digest::SHA256.file(file).hexdigest]
  next
 end
 target=evidence+'/real/'+relative
 FileUtils.mkdir_p(File.dirname(target))
 FileUtils.cp(file,target)
end
raise 'expected9images+2producerpayloads' unless omitted.size==11
File.write(evidence+'/omitted-images.tsv',"file\tbytes\tsha256\n"+omitted.sort.map{|r|r.join("\t")+"\n"}.join)
%w[verify-performance-fixed-path-real.sh verify-performance-harness-baseline.sh].each{|n|FileUtils.cp(base+'/'+n,evidence)}
FileUtils.cp(__FILE__,evidence)
%w[test.log DONE].each{|n|FileUtils.cp(base+'/performance-harness-baseline/'+n,evidence+'/old-harness-'+n)}
File.write(evidence+'/stub-verification-observation.txt',"Observed tool session84464 returned status0 with the existing fixture-selection and fixed-path controls passing. Session92023 confirms the old harness fails the new stale-active-image assertion. Successful stub artifacts are cleaned by the test; these are observations of tool results, not reconstructed raw stdout logs. The final sources and the real control's source/tool hashes are retained. Earlier sandbox time-l/sysctl denial and uncanonical TMPDIR test expectation remain separate below.\n")
{'sandbox-denial'=>'Mq5Kz0','uncanonical-test-expectation'=>'8w2egO'}.each do |name,suffix|
 origin='/var/folders/5z/y3j28hyn6hv01p399x9lwmp00000gn/T/meh-performance-fixtures.'+suffix
 target=evidence+'/earlier-controls/'+name
 FileUtils.mkdir_p(target)
 Dir.glob(origin+'/*.log').each{|p|FileUtils.cp(p,target)}
 FileUtils.cp(origin+'/build-calls.tsv',target) if File.file?(origin+'/build-calls.tsv')
 file=origin+'/paired/builds/hot_loop/llvm/build.stderr'
 FileUtils.cp(file,target+'/first-build.stderr') if File.file?(file)
end
%w[bench/darwin-arm64/performance/run.sh tests/bench/performance_fixture_selection_test.sh].each do |n|
 target=evidence+'/source/'+n
 FileUtils.mkdir_p(File.dirname(target))
 FileUtils.cp(root+'/'+n,target)
 original,err,status=Open3.capture3('git','-C',root,'show','HEAD:'+n)
 raise err unless status.success?
 File.write(target+'.original',original)
end
FileUtils.cp(base+'/performance-fixed-path-draft/performance_fixture_selection_test.sh',evidence+'/test-before-canonicalisation.sh')
files=Dir.glob(evidence+'/**/*').select{|p|File.file?(p)}.sort
File.write(evidence+'/SHA256SUMS',files.map{|p|"#{Digest::SHA256.file(p).hexdigest}  #{p.delete_prefix(evidence+'/')}\n"}.join)
raise 'tar failed' unless system('tar','-czf',report+'/performance-fixed-path-evidence.tar.gz','-C',evidence,'.')
check=base+'/performance-fixed-path-archive-check'
raise 'check exists' if File.exist?(check)
FileUtils.mkdir_p(check)
raise 'extract failed' unless system('tar','-xzf',report+'/performance-fixed-path-evidence.tar.gz','-C',check)
Dir.chdir(check){raise 'manifest failed' unless system('shasum','-a','256','-c','SHA256SUMS',out:base+'/performance-fixed-path-archive-verification.log')}
FileUtils.cp(source+'/DONE',report+'/performance-fixed-path-verification.txt')
puts "Verified #{files.size} fixed-path harness evidence files"
