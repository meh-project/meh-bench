require 'digest';require 'open3';require 'fileutils'
b=File.expand_path(__dir__);main=File.expand_path('../../..',b)
r=main+'/bench/selfhost/results/arm64-frame-exits-2026-10-22'
raise 'diagnostics incomplete' unless %w[memory/DONE policy-assembly/DONE resources-DONE].all?{|p|File.file?(b+'/'+p)}
worktree=main+'/.bench-work/worktrees/arm64-frame-exits'
text,error,status=Open3.capture3('git','-C',worktree,'ls-files','-z','mehc','stdlib','scripts');raise error unless status.success?
File.open(b+'/promotion-source-match.tsv','w') do |out|
 out.puts "path\tsha256"
 text.split("\0").each do |rel|
  sha=Digest::SHA256.file(worktree+'/'+rel).hexdigest
  raise 'promotion differs from validated source: '+rel unless Digest::SHA256.file(main+'/'+rel).hexdigest==sha
  out.puts rel+"\t"+sha
 end
end
files=Dir.glob(b+'/*').select{|p|File.file?(p)}+%w[memory policy-assembly].flat_map{|d|Dir.glob(b+'/'+d+'/**/*',File::FNM_DOTMATCH).select{|p|!['.','..'].include?(File.basename(p)) && File.lstat(p).file?}}
manifest=b+'/diagnostic-payload.sha256';files=files.reject{|p|p==manifest}.uniq.sort
records=files.map{|p|[p.delete_prefix(b+'/'),File.size(p),Digest::SHA256.file(p).hexdigest]}
File.write(manifest,records.map{|p,z,h|h+'  '+p+"\n"}.join)
records << ['diagnostic-payload.sha256',File.size(manifest),Digest::SHA256.file(manifest).hexdigest]
list=r+'/diagnostic-files.list';File.write(list,records.map(&:first).join("\n")+"\n")
check=main+'/.bench-work/evidence/arm64-frame-exits-diagnostic-check'
raise 'check exists' if File.exist?(check)
s,e,v=Open3.capture3('du','-sk',main+'/.bench-work');raise e unless v.success?
raise 'verification space guard' unless s.split.first.to_i*1024+records.sum{|p,z,h|z}+20_000_000<3_000_000_000
archive=r+'/diagnostic-evidence.tar.gz';raise 'archive exists' if File.exist?(archive)
raise 'archive failed' unless system('tar','-czf',archive,'-C',b,'-T',list)
raise 'gzip failed' unless system('gzip','-t',archive)
FileUtils.mkdir(check);raise 'extraction failed' unless system('tar','-xzf',archive,'-C',check)
File.open(r+'/diagnostic-archive-check.log','w') do |log|
 records.each do |p,z,h|
  raise 'extraction mismatch '+p unless File.size(check+'/'+p)==z && Digest::SHA256.file(check+'/'+p).hexdigest==h
  log.puts p+': OK'
 end
 actual=Dir.glob(check+'/**/*',File::FNM_DOTMATCH).select{|p|!['.','..'].include?(File.basename(p)) && File.lstat(p).file?}.map{|p|p.delete_prefix(check+'/')}.sort
 raise 'extraction inventory mismatch' unless actual==records.map(&:first).sort
end
records.each{|p,z,h|raise 'closing original '+p unless File.size(b+'/'+p)==z && Digest::SHA256.file(b+'/'+p).hexdigest==h}
File.open(r+'/SHA256SUMS','a'){|f|f.puts Digest::SHA256.file(archive).hexdigest+'  diagnostic-evidence.tar.gz'}
FileUtils.rm_r(check)
# The current and predecessor builders and normal third stay working. Restore
# these exact recorded payload paths before replaying resource/cache manifests.
retire=%w[memory/baseline/output memory/candidate/output policy-assembly/cache compiler-pairs/cache-baseline compiler-pairs/cache-candidate]
File.write(b+'/diagnostic-retired-paths.txt',retire.join("\n")+"\n")
retire.each{|p|f=b+'/'+p;File.directory?(f) ? FileUtils.rm_r(f) : File.unlink(f)}
puts "Verified #{records.size} independently restored files, complete inventory, sizes and hashes, then closing originals. Retired only listed completed images/caches."
puts Digest::SHA256.file(archive).hexdigest+'  diagnostic-evidence.tar.gz'
