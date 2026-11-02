require 'csv'
require 'open3'
root=File.dirname(__FILE__)
CSV.read(root+'/inputs.tsv',headers:true,col_sep:"\t").each do |row|
 out,err,status=Open3.capture3({'MEH_LEAK'=>'1','MEHPROCS'=>'1'},root+'/exact-coroutine',row['gzip'],row['input'])
 abort row['input']+": #{out} #{err}" unless status.success? && out==row['bytes']+" bytes identical\n" && err=="meh leak report: 0 object(s) never freed (0 bytes total)\n"
 puts row['input']+': bytes identical, zero leaks'
end
