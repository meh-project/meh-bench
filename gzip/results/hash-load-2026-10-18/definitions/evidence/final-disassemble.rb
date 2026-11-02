require 'open3'
root=File.dirname(__FILE__)
%w[baseline shared values locals].each do |v|
 s,e,status=Open3.capture3('/opt/homebrew/opt/llvm/bin/llvm-objdump','-d',"#{root}/#{v}-symbols")
 abort e unless status.success?
 marker=/<_mehfn\.deflate\.dfdeflateMatchInsertRange>:/
 first=s.lines.index { |l| l.match?(marker) }; abort 'missing range' unless first
 lines=s.lines.drop(first)
 last=lines.drop(1).index { |l| l.match?(/^[0-9a-f]+ <_/) }
 lines=lines.take(last+1) if last
 File.write("#{root}/#{v}-range.disassembly",lines.join)
end
