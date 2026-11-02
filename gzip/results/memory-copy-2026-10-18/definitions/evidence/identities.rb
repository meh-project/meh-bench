require 'open3'
require 'digest'
require 'csv'
root=File.dirname(__FILE__)
rows=[]
%w[baseline baseline-symbols tables tables-symbols copy word-copy compact-copy leaf-copy production production-symbols production-final production-final-symbols coroutine-baseline coroutine-leaf coroutine-final-symbols compress-baseline compress-production compress-final].each do |v|
 path=root+'/'+v; next unless File.file?(path)
 out,err,status=Open3.capture3('/opt/homebrew/opt/llvm/bin/llvm-objdump','-s','--section=__text',path)
 abort err unless status.success?
 bytes=out.lines.map { |l| m=l.match(/^\s*[0-9a-f]+\s+((?:[0-9a-f]{8}\s+){1,4})/); m && m[1].split.join }.compact.join
 abort 'empty text' if bytes.empty?
 rows<<[v,File.size(path),Digest::SHA256.file(path).hexdigest,bytes.length/2,Digest::SHA256.hexdigest([bytes].pack('H*'))]
end
File.write(root+'/code-identities.tsv',"variant\tfile_bytes\tfile_sha256\ttext_bytes\ttext_sha256\n"+rows.map { |r| r.join("\t")+"\n" }.join)
%w[baseline tables production production-final].each do |v|
 plain=rows.find { |r| r[0]==v }; symbols=rows.find { |r| r[0]==v+'-symbols' }
 next unless plain && symbols
 abort "symbol text mismatch #{v}" unless plain[3..4]==symbols[3..4]
end
co=rows.find { |r| r[0]=='coroutine-leaf' }; co_symbols=rows.find { |r| r[0]=='coroutine-final-symbols' }
abort 'coroutine symbol text mismatch' if co && co_symbols && co[3..4]!=co_symbols[3..4]
before=rows.find { |r| r[0]=='compress-baseline' };after=rows.find { |r| r[0]=='compress-final' }
if before && after && before[3..4]!=after[3..4]
 puts "compression executable retains decoder code: text changes by #{after[3]-before[3]} bytes; verify ordinary compression separately"
end
puts 'code identities verified'
