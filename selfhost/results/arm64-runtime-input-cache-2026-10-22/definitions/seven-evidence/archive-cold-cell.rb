require 'digest'; require 'fileutils'; require 'open3'; require 'tempfile'; require 'zlib'; require 'rubygems/package'
b = File.expand_path(__dir__); root = File.expand_path('../../..', b)
pair = Integer(ARGV.fetch(0)); raise 'pair' unless (1..15).include?(pair)
cell = b+'/cold-pairs'
r = root + '/bench/selfhost/results/arm64-runtime-input-cache-2026-10-22/cold-confirmation/pair-'+pair.to_s
raise 'incomplete cell' unless %w[cache-baseline cache-candidate].all? { |p| File.directory?(cell+'/'+p) }
FileUtils.mkdir_p(r)
manifest = cell + '/pair-'+pair.to_s+'-payload.sha256'
cache_files = %w[cache-baseline cache-candidate].flat_map { |p| Dir.glob(cell+'/'+p+'/**/*', File::FNM_DOTMATCH) }
raise 'unexpected cache symlink' if cache_files.any? { |p| File.symlink?(p) }
files = (cache_files + Dir.glob(cell+'/cold-'+pair.to_s+'-*') + [cell+'/pair-'+pair.to_s+'.tsv',cell+'/pair-'+pair.to_s+'-sources-after']).select { |p| !['.','..'].include?(File.basename(p)) && File.lstat(p).file? && p != manifest }.uniq.sort
records = files.map { |p| [p.delete_prefix(root+'/'), File.size(p), Digest::SHA256.file(p).hexdigest] }
File.write(manifest, records.map { |p,z,h| h+'  '+p+"\n" }.join)
records << [manifest.delete_prefix(root+'/'), File.size(manifest), Digest::SHA256.file(manifest).hexdigest]
list = r+'/payload.list'; File.write(list, records.map(&:first).join("\n")+"\n")
s,e,v = Open3.capture3('du','-sk',root+'/.bench-work'); raise e unless v.success?
raise 'single-file extraction reserve' unless s.split.first.to_i*1024+records.map { |p,z,h| z }.max+20_000_000 < 3_000_000_000
relative = r.delete_prefix(root+'/')+'/cache-evidence.tar.gz'
a = File.expand_path('~/.local/share/meh/benchmark-archives')+'/'+relative
FileUtils.mkdir_p(File.dirname(a)); raise 'archive exists' if File.exist?(a)
raise 'tar failed' unless system({'COPYFILE_DISABLE'=>'1'}, 'tar','-czf',a,'-C',root,'-T',list)
expected = records.map { |p,z,h| [p,[z,h]] }.to_h
def pax_records(data)
 out={}; offset=0
 while offset<data.bytesize
  space=data.index(' ',offset); raise 'PAX record length' unless space
  length=Integer(data.byteslice(offset,space-offset)); raise 'PAX record boundary' unless length>space-offset+2 && offset+length<=data.bytesize
  record=data.byteslice(space+1,offset+length-space-1); raise 'PAX newline' unless record.end_with?("\n")
  key,value=record.delete_suffix("\n").split('=',2); raise 'PAX key/value' unless value
  out[key]=value; offset+=length
 end
 out
end
seen=[]; links=[]; pending={}; global={}
File.open(r+'/verification-check.log','w') do |log|
 Zlib::GzipReader.open(a) do |gz|
  Gem::Package::TarReader.new(gz) do |tar|
   tar.each do |entry|
    kind=entry.header.typeflag
    if kind=='x' || kind=='g'
     fields=pax_records(entry.read)
     kind=='g' ? global.merge!(fields) : pending.merge!(fields)
     next
    end
    fields=global.merge(pending); pending={}
    p=(fields['path'] || entry.full_name).delete_prefix('./')
    next if kind=='5'
    raise 'unexpected entry '+p unless expected.key?(p) && !seen.include?(p)
    z,h=expected.fetch(p)
    if kind=='1'
     links << [p,(fields['linkpath'] || entry.header.linkname).delete_prefix('./')]
    else
     raise 'unexpected payload type '+p unless entry.file?
     Tempfile.create('archive-payload-',b) do |file|
      while (chunk=entry.read(65536)) && !chunk.empty?; file.write(chunk); end
      file.flush
      raise 'extracted payload '+p unless File.size(file.path)==z && Digest::SHA256.file(file.path).hexdigest==h
     end
    end
    seen << p; log.puts p+': OK'
   end
  end
  gz.read(65536) until gz.eof?
 end
 raise 'dangling PAX metadata' unless pending.empty?
 links.each { |p,target| raise 'hardlink '+p unless seen.include?(target) && expected.fetch(p)==expected.fetch(target) }
 raise 'complete inventory' unless seen.sort==expected.keys.sort
 expected.each { |p,(z,h)| raise 'closing original '+p unless File.size(root+'/'+p)==z && Digest::SHA256.file(root+'/'+p).hexdigest==h }
 log.puts "Independent sequential file extraction, PAX paths/linkpaths, size/SHA, hardlinks, full inventory, gzip trailer and closing originals passed (#{seen.size} files)."
end
File.open(a,'r+'){|f|f.fsync}
File.symlink(a,r+'/cache-evidence.tar.gz')
File.write(r+'/SHA256SUMS',Digest::SHA256.file(a).hexdigest+'  cache-evidence.tar.gz'+"\n")
retire=%w[cache-baseline cache-candidate]
File.write(r+'/retired-paths.txt',retire.map { |p| cell+'/'+p }.join("\n")+"\n")
retire.each { |p| p=cell+'/'+p; raise 'retirement absent '+p unless File.exist?(p); File.directory?(p) ? FileUtils.rm_r(p) : File.unlink(p) }
puts "Pair #{pair}: archived and independently verified #{seen.size} payloads before retiring only both completed role caches."
