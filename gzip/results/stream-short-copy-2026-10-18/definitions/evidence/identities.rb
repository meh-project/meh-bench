require 'open3'
require 'digest'
root=File.dirname(__FILE__)
variants=%w[stream/baseline stream/baseline-symbols stream/candidate stream/short-only stream/coroutine-short-only stream/leaf-trial stream/coroutine-leaf-trial stream/packed-expressions stream/coroutine-packed-expressions stream/packed-locals stream/coroutine-packed-locals stream/base-trial stream/coroutine-base-trial stream/direct-trial stream/coroutine-direct-trial stream/production stream/production-symbols stream/coroutine-baseline stream/coroutine-final stream/coroutine-final-symbols baseline production-final compress-baseline compress-final]
rows=[]
variants.each do |v|
 path=root+'/'+v
 out,err,status=Open3.capture3('/opt/homebrew/opt/llvm/bin/llvm-objdump','-s','--section=__text',path)
 abort err unless status.success?
 bytes=out.lines.map { |l| m=l.match(/^\s*[0-9a-f]+\s+((?:[0-9a-f]{8}\s+){1,4})/); m && m[1].split.join }.compact.join
 abort 'empty text' if bytes.empty?
 rows<<[v,File.size(path),Digest::SHA256.file(path).hexdigest,bytes.length/2,Digest::SHA256.hexdigest([bytes].pack('H*'))]
end
File.write(root+'/code-identities.tsv',"variant\tfile_bytes\tfile_sha256\ttext_bytes\ttext_sha256\n"+rows.map { |r| r.join("\t")+"\n" }.join)
%w[stream/baseline stream/production stream/coroutine-final].each do |v|
 a=rows.find { |r| r[0]==v }; b=rows.find { |r| r[0]==v+'-symbols' }
 abort "symbol text differs: #{v}" unless a[3..4]==b[3..4]
end
a=rows.find { |r| r[0]=='stream/candidate' }; b=rows.find { |r| r[0]=='stream/short-only' }
abort 'private and root short-only candidates differ' unless a[3..4]==b[3..4]
puts 'all instruction-section identity checks passed'
%w[baseline compress-baseline].each do |v|
 a=rows.find { |r| r[0]==v }; b=rows.find { |r| r[0]==(v=='baseline' ? 'production-final' : 'compress-final') }
 puts "#{v}: instruction section #{b[3]-a[3]} bytes, identical=#{a[3..4]==b[3..4]}"
end
%w[stream/baseline-symbols stream/production-symbols stream/coroutine-final-symbols].each do |v|
 out,err,status=Open3.capture3('/opt/homebrew/opt/llvm/bin/llvm-objdump','-d',root+'/'+v)
 abort err unless status.success?
 lines=out.lines
 %w[GzipInflateState_emitMatch GzipInflateState_emitStored GzipInflateState_readInto gzipInflateShortMatch gzipInflateMatch gzipInflateStored].each do |fn|
  first=lines.index { |l| l.include?('<_mehfn.gzip.'+fn+'>:') }
  unless first
   path=root+'/'+v.gsub('/','-')+'-'+fn+'.disassembly'
   File.delete(path) if File.file?(path)
   puts "#{v}: #{fn} absent (unreachable in this fixture)"
   next
  end
  last=lines.drop(first+1).index { |l| l.match?(/^[0-9a-f]+ <_/) }
  code=last ? lines[first,last+1] : lines.drop(first)
  File.write(root+'/'+v.gsub('/','-')+'-'+fn+'.disassembly',code.join)
  puts "#{v}: #{fn}, #{code.length} lines"
 end
end
