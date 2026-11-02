require 'digest'; require 'fileutils'; require 'open3'
b=File.expand_path(__dir__); main=File.expand_path('../../..',b)
old=main+'/.bench-work/evidence/arm64-local-list-stores'; archive=old+'/programmes.tar.gz'
raise 'archive identity' unless Digest::SHA256.file(archive).hexdigest=='01beb487a352b4442b97fdaeff858414df93a73a097e647d3286d1316468b7dc'
def capture(*args)
 s,e,v=Open3.capture3(*args); raise e unless v.success?; s
end
records=capture('tar','-xOf',archive,'programmes.payload.sha256').lines.map { |l| h,p=l.chomp.split('  ',2); [p,h] }.to_h
fixtures=File.readlines(old+'/programmes/fixtures.txt',chomp:true); raise 'fixture count' unless fixtures.size==13 && fixtures.uniq.size==13
File.open(b+'/programme-input-identities.tsv','w') do |log|
 log.puts "path\tbytes\tsha256\trestored"
 fixtures.each do |f|
  %w[baseline-direct darwin-arm64 llvm].each do |role|
   p='programmes/builds/'+f+'/'+role+'/program'; path=old+'/'+p; h=records.fetch(p); restored=false
   unless File.file?(path)
    data=capture('tar','-xOf',archive,p); raise 'restored image' unless Digest::SHA256.hexdigest(data)==h
    FileUtils.mkdir_p(File.dirname(path)); File.binwrite(path,data); File.chmod(0755,path); restored=true
   end
   raise 'image identity '+p unless Digest::SHA256.file(path).hexdigest==h
   log.puts [path,File.size(path),h,restored].join("\t")
  end
 end
end
# This is an archived source snapshot, not a live worktree or installed library.
frozen=main+'/.bench-work/worktrees/arm64-local-list-stores'
raise 'frozen library already present' if File.exist?(frozen+'/stdlib')
FileUtils.mkdir_p(frozen)
source=capture('git','-C',main,'archive','182c3adda87ae28f41f84aa9d03e0f21bb6c3783','stdlib')
s,e,v=Open3.capture3('tar','-xf','-','-C',frozen,stdin_data:source); raise e unless v.success?
File.readlines(old+'/programmes/source-files.sha256').each do |line|
 h,p=line.chomp.split('  ',2); next unless p.start_with?('stdlib/')
 raise 'frozen source '+p unless Digest::SHA256.file(frozen+'/'+p).hexdigest==h
end
puts 'Authenticated 39 original images and restored frozen library with original source inventory.'
