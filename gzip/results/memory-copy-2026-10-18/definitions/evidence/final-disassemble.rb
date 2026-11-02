require 'open3'
root=File.dirname(__FILE__)
%w[baseline-symbols production-symbols production-final-symbols coroutine-final-symbols].each do |v|
 out,err,status=Open3.capture3('/opt/homebrew/opt/llvm/bin/llvm-objdump','-d',root+'/'+v)
 abort err unless status.success?
 lines=out.lines
 names=%w[dfdeflateInflateCodes]
 names<<'dfdeflateInflateCopyMatch' if v!='baseline-symbols'
 names.each do |fn|
  first=lines.index { |l| l.include?("<_mehfn.deflate.#{fn}>:") };abort "missing #{fn}" unless first
  last=lines.drop(first+1).index { |l| l.match?(/^[0-9a-f]+ <_/) }
  code=last ? lines[first,last+1] : lines.drop(first)
  File.write(root+'/'+v+'-'+fn+'.disassembly',code.join)
  puts "#{v} #{fn}: #{code.length} lines"
 end
end
