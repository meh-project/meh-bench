require 'open3'
require 'fileutils'
require 'digest'
root=File.dirname(__FILE__)
inputs = Dir['/tmp/meh-compression-audit/{mixed,text,source,random}.input'].sort + Dir['/tmp/meh-compression-corpora/inputs/**/*'].select { |p| File.file?(p) }.sort + Dir['/tmp/meh-gzip-overlap-flush-20261018/periodic-*.input'].sort
FileUtils.mkdir_p(root+'/inputs')
File.open(root+'/inputs.tsv','w') do |f|
 f.puts "input\tgzip\tbytes\tsha256\tgzip_sha256"
 inputs.each_with_index do |input,i|
  encoded,err,status=Open3.capture3('gzip','-9','-c',input)
  abort err unless status.success?
  compressed="#{root}/inputs/#{i}.gz"
  File.binwrite(compressed,encoded)
  f.puts [input,compressed,File.size(input),Digest::SHA256.file(input).hexdigest,Digest::SHA256.hexdigest(encoded)].join("\t")
 end
end
puts "#{inputs.length} inputs"
