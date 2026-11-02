work=ARGV.fetch(0)
names=%w[chanRecv coroWorkerLoop fmtDecimalScale]
%w[control candidate].each do |variant|
 selected=false;lines=[]
 File.foreach("#{work}/#{variant}.dis") do |line|
  if line =~ /^[0-9a-f]+ <([^>]+)>:/
   selected=names.include?($1.sub('_mehfn.',''))
  end
  lines<<line if selected
 end
 File.write("#{work}/focused-#{variant}.dis",lines.join)
end
