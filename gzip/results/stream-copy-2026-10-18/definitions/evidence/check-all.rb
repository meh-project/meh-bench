require 'csv'
require 'open3'
root=File.dirname(__FILE__)
CSV.read(root+'/inputs.tsv',headers:true,col_sep:"\t").each do |row|
 out,err,status=Open3.capture3(root+'/check/verify',row['gzip'],row['input'])
 abort "#{row['input']}: #{out} #{err}" unless status.success? && err.empty?
 puts "#{row['input']}: #{out}"
end
