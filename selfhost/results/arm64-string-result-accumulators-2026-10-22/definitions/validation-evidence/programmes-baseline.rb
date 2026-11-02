require 'digest'
require 'fileutils'
require 'open3'
require 'json'
b=File.expand_path(__dir__);main=File.expand_path('../../..',b)
prior=File.expand_path('../arm64-local-list-stores/programmes',b)
archive=File.dirname(prior)+'/programmes.tar.gz'
raise 'cohort incomplete' unless File.file?(b+'/SEVEN-DONE')
raise 'archive changed' unless Digest::SHA256.file(archive).hexdigest=='01beb487a352b4442b97fdaeff858414df93a73a097e647d3286d1316468b7dc'
def capture(*args)
 text,error,status=Open3.capture3(*args);raise error unless status.success?;text
end
records=capture('tar','-xOf',archive,'programmes.payload.sha256').lines.to_h{|l|h,p=l.chomp.split('  ',2);[p,h]}
worktree=main+'/.bench-work/worktrees/arm64-string-result-accumulators'
oldtree=main+'/.bench-work/worktrees/arm64-local-list-stores'
revision=capture('git','-C',worktree,'rev-parse','HEAD')
raise 'frozen worktree dirty' unless capture('git','-C',worktree,'status','--porcelain').empty?
producer=b+'/compiler-pairs/builders/baseline'
raise 'producer' unless Digest::SHA256.file(producer).hexdigest=='0adf11098a1d3a3cb6d7d3c05d7700872647051178105d7faa5fb8979760eb09'
out=b+'/programmes-baseline';raise 'output exists' if File.exist?(out);FileUtils.mkdir_p(out)
guards={archive=>Digest::SHA256.file(archive).hexdigest,producer=>Digest::SHA256.file(producer).hexdigest,__FILE__=>Digest::SHA256.file(__FILE__).hexdigest}
capture('git','-C',worktree,'ls-files','-z','mehc','stdlib','scripts').split("\0").each do |rel|
 path=worktree+'/'+rel;guards[path]=Digest::SHA256.file(path).hexdigest

end
fixtures=File.readlines(prior+'/fixtures.txt',chomp:true);raise 'inventory' unless fixtures.size==13 && fixtures.uniq.size==13
paths=fixtures.map{|f|prior+'/builds/'+f+'/darwin-arm64/build-args.json'}+[prior+'/fixtures.txt',prior+'/source-files.sha256']+Dir.glob(prior+'/inputs/*')+fixtures.flat_map{|f|%w[baseline-direct darwin-arm64 llvm].map{|r|prior+'/builds/'+f+'/'+r+'/program'}}
paths.each do |path|
 sha=records.fetch('programmes/'+path.delete_prefix(prior+'/'));raise 'archived input changed: '+path unless Digest::SHA256.file(path).hexdigest==sha;guards[path]=sha
end
File.readlines(prior+'/source-files.sha256').each do |line|
 sha,rel=line.chomp.split('  ',2);next unless rel.start_with?('stdlib/')
 path=oldtree+'/'+rel;raise 'frozen stdlib changed: '+rel unless Digest::SHA256.file(path).hexdigest==sha
 guards[path]=sha
end
# Keep original fixture, stdlib, output and runtime-wrapper cache pathnames.
# Recreate only the explicitly retired, derived build-cache directory.
raise 'candidate gate' unless File.file?(b+'/programmes/DONE')
raise 'active output exists' if File.exist?(prior+'/build-program')
# Reuse the candidate's freshly prepared dependencies at the same frozen path.
normaliser=main+'/scripts/normalise-macho.pl'
helper=File.expand_path('../strings-prefix-no-copy/normalise-executable-runtime-path.pl',b)
controls=File.expand_path('../strings-prefix-no-copy/executable-normalisation-controls.sh',b)
[normaliser,helper,controls].each{|p|guards[p]=Digest::SHA256.file(p).hexdigest}
capture('bash',controls)
canonical=lambda do |image|
 strings=capture('/usr/bin/strings','-a',image)
 matches=strings.lines.map(&:strip).select{|l|l.match?(/\A#{Regexp.escape(prior+'/build-cache/runtime-static/')}[0-9a-f]{8}\/meh_runtime_static\.meh\z/)}.uniq
 raise 'wrapper inventory' unless matches.size==1
 copy=out+'/normalise.image';FileUtils.cp(image,copy)
 signed=capture('perl',normaliser,'signature',copy).strip;raise 'signature marker' unless %w[0 1].include?(signed)
 capture('/usr/bin/codesign','--remove-signature',copy) if signed=='1'
 File.binwrite(copy+'.content',capture('perl',normaliser,'uuid',copy))
 value=capture('perl',helper,copy+'.content',matches.first,'require-source')
 File.unlink(copy);File.unlink(copy+'.content');Digest::SHA256.hexdigest(value)
end
env=%w[MEH_RUNTIME MEH_RUNTIME_LIB MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_PROFILE MEH_PROFILE_OUTPUT MEH_LEAK MEH_TRACE_PHASES MEH_MEMORY_STATS CXX].to_h{|k|[k,nil]}
env.merge!('MEHPROCS'=>'1','MEH_LLVM_SHARDS'=>'1','MEH_ARM64_PIPELINE'=>'neon','MEH_CACHE_DIR'=>prior+'/build-cache','TMPDIR'=>b+'/tmp')
File.open(out+'/identities.tsv','w') do |log|
 log.puts "fixture\tbaseline_bytes\tcandidate_bytes\tcanonical_equal\tbaseline_sha256\tcandidate_sha256"
 fixtures.each do |fixture|
  work=out+'/'+fixture;FileUtils.mkdir_p(work)
  args=JSON.parse(File.read(prior+'/builds/'+fixture+'/darwin-arm64/build-args.json'))
  args=args.drop(8) # discard timeout/time/resource prefix; replace producer below
  raise 'original build argument structure' unless args[1]=='build'
  args[0]=producer
  stdout,stderr,status=Open3.capture3(env,'gtimeout','-k','5','180',*args)
  File.binwrite(work+'/build.stdout',stdout);File.binwrite(work+'/build.stderr',stderr)
  raise 'build failed '+fixture unless status.success?
  image=work+'/program';FileUtils.mv(prior+'/build-program',image)
  stdout,stderr,status=Open3.capture3(env,'gtimeout','-k','5','30',image)
  File.binwrite(work+'/stdout',stdout);File.binwrite(work+'/stderr',stderr)
  raise 'semantics '+fixture unless status.success? && stderr.empty? && stdout==File.binread(prior+'/inputs/'+fixture+'.expected')
  baseline=prior+'/builds/'+fixture+'/darwin-arm64/program'
  a=canonical.call(baseline);c=canonical.call(image)
  raise 'generated output changed '+fixture unless a==c && File.size(baseline)==File.size(image)
  log.puts [fixture,File.size(baseline),File.size(image),true,a,c].join("\t");log.flush
  puts fixture+': semantics and complete image identity pass';STDOUT.flush
 end
end
guards.each{|p,h|raise 'closing input '+p unless Digest::SHA256.file(p).hexdigest==h}
File.write(out+'/inputs.sha256',guards.map{|p,h|h+'  '+p+"\n"}.join)
raise 'closing worktree changed' unless capture('git','-C',worktree,'rev-parse','HEAD')==revision && capture('git','-C',worktree,'status','--porcelain').empty?
File.write(out+'/DONE',"Thirteen fresh candidate builds pass exact semantic controls and whole-image identity to authenticated accepted-store outputs under controlled UUID/signature/exact-wrapper-key normalisation. Prior baseline and LLVM image identities, all fixture inputs and complete source/tool/controller/producer guards close. Original programme images and measurements retained. Recreated derived cache must be archived and independently verified before retirement. No new runtime speed claim; original per-workload runtime results remain applicable to identical candidate images.\n")
