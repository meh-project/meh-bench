require 'open3'
require 'digest'
root=File.dirname(__FILE__)
File.open("#{root}/final-code-identities.tsv",'w') do |f|
 f.puts "variant\tstripped_text_sha256\tsymbol_text_sha256\ttext_bytes"
 %w[baseline shared values locals].each do |name|
  results=[name,"#{name}-symbols"].map do |v|
   stdout,stderr,status=Open3.capture3('/opt/homebrew/opt/llvm/bin/llvm-objdump','-s','--section=__text',"#{root}/#{v}")
   abort stderr unless status.success?
   bytes=stdout.lines.map { |l| m=l.match(/^\s*[0-9a-f]+\s+((?:[0-9a-f]{8}\s+){1,4})/); m && m[1].split.join }.compact.join
   abort 'empty text' if bytes.empty?
   [Digest::SHA256.hexdigest([bytes].pack('H*')),bytes.length/2]
  end
  abort "text mismatch #{name}" unless results[0]==results[1]
  f.puts [name,results[0][0],results[1][0],results[0][1]].join("\t")
 end
end
