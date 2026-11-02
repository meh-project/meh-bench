require 'open3'
root=File.dirname(__FILE__)
%w[stream/profile stream/production-symbols].each do |name|
 out,err,status=Open3.capture3('/opt/homebrew/opt/llvm/bin/llvm-objdump','-d',root+'/'+name)
 abort err unless status.success?
 lines=out.lines
 %w[emitMatch emitStored].each do |fn|
  first=lines.index { |l| l.include?("<_mehfn.gzip.GzipInflateState_#{fn}>:") }
  abort "missing #{fn}" unless first
  last=lines.drop(first+1).index { |l| l.match?(/^[0-9a-f]+ <_/) }
  section=last ? lines[first,last+1] : lines.drop(first)
  File.write(root+'/'+name.gsub('/','-')+'-'+fn+'.disassembly',section.join)
 end
end
