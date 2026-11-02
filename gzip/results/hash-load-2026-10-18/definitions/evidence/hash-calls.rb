require 'open3'
r=File.dirname(__FILE__)
File.open("#{r}/hash-calls.tsv",'w') do |out|
 out.puts "variant\tcaller\tcallee\tstatic_calls"
 %w[baseline shared values locals].each do |variant|
  s,e,status=Open3.capture3('/opt/homebrew/opt/llvm/bin/llvm-objdump','-d',"#{r}/#{variant}-symbols"); abort e unless status.success?
  caller=nil; counts=Hash.new(0)
  s.each_line do |line|
   heading=line.match(/^[0-9a-f]+ <(_[^>]+)>:/); caller=heading[1] if heading
   callee=line.match(/\bbl\s+[^\n]*<(_mehfn\.deflate\.dfdeflateMatchHash(?:Short|Long))>/)
   counts[[caller,callee[1]]]+=1 if callee
  end
  if counts.empty?
   out.puts [variant,'all','hash helpers',0].join("\t")
  else
   counts.sort.each { |(a,b),count| out.puts [variant,a,b,count].join("\t") }
  end
 end
end
