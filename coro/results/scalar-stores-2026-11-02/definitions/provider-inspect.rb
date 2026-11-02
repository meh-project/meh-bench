require 'open3'
work=ARGV.fetch(0)
tool,status=Open3.capture2('sh','scripts/llvm-tool.sh','llvm-objdump');abort unless status.success?
counts={}
%w[control candidate].each do |variant|
 path=Dir["#{work}/cache-#{variant}/runtime-static/**/libmeh_runtime.a"].fetch(0)
 text,status=Open3.capture2(tool.strip,'-d','--no-show-raw-insn',path);abort unless status.success?
 File.write("#{work}/provider-#{variant}.dis",text)
 counts[variant]={};name=nil
 text.each_line do |line|
  if line =~ /^[0-9a-f]+ <([^>]+)>:/
   name=$1;counts[variant][name]=0
  elsif name && line =~ /^\s*[0-9a-f]+:\s+(.+)$/
   counts[variant][name]+=1
  end
 end
end
File.open("#{work}/provider-codegen.tsv",'w') do |out|
 out.puts "function\tcontrol_instructions\tcandidate_instructions\tdelta"
 counts['control'].each do |name,n|
  m=counts['candidate'][name];next unless m && m!=n
  out.puts [name,n,m,m-n].join("\t")
 end
end
# Normalise link addresses on branch instructions; preserve all stack offsets,
# frame adjustments and growth reservation immediates for the focused review.
%w[control candidate].each do |variant|
 lines=File.readlines("#{work}/focused-#{variant}.dis").map do |line|
  line=line.sub(/^[0-9a-f]+ <([^>]+)>:/,'<\1>:').sub(/^\s*[0-9a-f]+:\s*/,'  ')
  if line =~ /^  (?:b(?:\.[a-z]+|l)?|cbnz|cbz|tbz|tbnz)\s/
   line=line.gsub(/0x[0-9a-f]+/,'TARGET')
  end
  line
 end
 File.write("#{work}/focused-#{variant}-normalised.dis",lines.join)
end
changed=counts['control'].keys.select{|n|counts['candidate'][n] && counts['control'][n]!=counts['candidate'][n]}
%w[control candidate].each do |variant|
 selected=false;lines=[]
 File.foreach("#{work}/provider-#{variant}.dis") do |line|
  selected=changed.include?($1) if line =~ /^[0-9a-f]+ <([^>]+)>:/
  lines<<line if selected
 end
 File.write("#{work}/focused-provider-#{variant}.dis",lines.join)
end
