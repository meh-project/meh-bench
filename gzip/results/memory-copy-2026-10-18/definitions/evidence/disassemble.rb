require 'open3'
root=File.dirname(__FILE__)
%w[baseline tables].each do |v|
 out,err,status=Open3.capture3('/opt/homebrew/opt/llvm/bin/llvm-objdump','-d',root+'/'+v+'-symbols')
 abort err unless status.success?
 lines=out.lines
 first=lines.index { |l| l.include?('<_mehfn.deflate.dfdeflateInflateCodes>:') }
 abort 'missing codes' unless first
 last=lines.drop(first+1).index { |l| l.match?(/^[0-9a-f]+ <_/) }
 code=last ? lines[first,last+1] : lines.drop(first)
 File.write(root+'/'+v+'-codes.disassembly',code.join)
 puts "#{v}: #{code.length} lines"
 puts code.grep(/\b(add|sub)\s+x\d+, sp|\[x29|\bx(19|20|21|22|23|24|25|26|27)\b/).first(15)
end
