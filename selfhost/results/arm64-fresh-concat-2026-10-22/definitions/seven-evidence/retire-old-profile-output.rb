require 'digest'; require 'zlib'; require 'rubygems/package'; require 'tempfile'
b=File.expand_path(__dir__)
old=File.expand_path('../arm64-cpu-after-register-identity',b)
a=old+'/evidence.tar.gz'; p=old+'/output'
sha='609996e81581de900f7b044ba3998ba15aa5a6888d947b156c15a3bce146e0ab'
raise 'archive identity' unless Digest::SHA256.file(a).hexdigest==sha
size=File.size(p); hash=Digest::SHA256.file(p).hexdigest; found=0
Zlib::GzipReader.open(a) do |gz|
 Gem::Package::TarReader.new(gz) do |tar|
  tar.each do |entry|
   next unless entry.full_name.delete_prefix('./')=='output'
   raise 'regular output' unless entry.file? && entry.header.size==size
   Tempfile.create('retention-check-',b) do |f|
    while (chunk=entry.read(65536)) && !chunk.empty?; f.write(chunk); end
    f.flush
    raise 'independent extracted output' unless File.size(f.path)==size && Digest::SHA256.file(f.path).hexdigest==hash
   end
   found+=1
  end
 end
 gz.read(65536) until gz.eof?
end
raise 'complete selected inventory' unless found==1
raise 'closing original' unless File.size(p)==size && Digest::SHA256.file(p).hexdigest==hash
File.write(b+'/retired-old-profile-output.tsv', "archive_sha256\tpath\tbytes\tsha256\n"+[sha,p,size,hash].join("\t")+"\n")
File.unlink(p)
puts 'Verified authenticated archive, independently extracted output size/SHA, exact selected inventory, full gzip consumption and closing original before retiring completed profile output. Archive, producer and analyses remain; restore output before replaying historical manifests.'
