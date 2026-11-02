require 'csv';require 'digest';require 'fileutils'
root='/Users/orb/src/meh';store=File.expand_path('~/.local/share/meh/benchmark-archives')
paths=%w[cache-key-streaming-hash arm64-borrowed-signature-index writefile-deferred-copies arm64-release-assembly-pieces].map{|n|'.bench-work/evidence/'+n+'/evidence.tar.gz'}
rows=[]
paths.each do |relative|
 source=root+'/'+relative;raise 'not a regular archive' unless File.file?(source) && !File.symlink?(source)
 size=File.size(source);hash=Digest::SHA256.file(source).hexdigest
 dest=store+'/'+relative;FileUtils.mkdir_p(File.dirname(dest))
 if File.exist?(dest)
  raise 'stored identity mismatch' unless File.size(dest)==size && Digest::SHA256.file(dest).hexdigest==hash
 else
  temp=dest+'.copy-'+Process.pid.to_s
  begin
   File.open(source,'rb'){|input|File.open(temp,'wb'){|output|IO.copy_stream(input,output);output.flush;output.fsync}}
   raise 'copy identity mismatch' unless File.size(temp)==size && Digest::SHA256.file(temp).hexdigest==hash
   File.rename(temp,dest)
  ensure
   File.unlink(temp) if File.file?(temp)
  end
 end
 raise 'closing original changed' unless File.size(source)==size && Digest::SHA256.file(source).hexdigest==hash
 link=source+'.link-'+Process.pid.to_s
 File.symlink(dest,link);File.rename(link,source)
 raise 'linked bytes changed' unless File.size(source)==size && Digest::SHA256.file(source).hexdigest==hash
 rows << [relative,size,hash,dest]
end
report=root+'/bench/selfhost/results/arm64-runtime-input-cache-2026-10-22/working-archives.tsv'
CSV.open(report,'w',col_sep:"\t"){|f|f << %w[path bytes sha256 external_path];rows.each{|r|f << r}}
puts "Relocated #{rows.size} opaque verified archives (#{rows.sum{|r|r[1]}} bytes); original paths remain readable through links. No payload retired."
