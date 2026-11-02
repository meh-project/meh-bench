require 'csv'
require 'open3'
require 'digest'
root=File.dirname(__FILE__)
env=ENV.to_h.reject { |key,_| key.start_with?('MEH','BENCH_','GO') }
env['MEH_LEAK']='1'
env['MEHPROCS']='1'
CSV.read(root+'/inputs.tsv',headers:true,col_sep:"\t").each do |row|
 abort 'input identity differs' unless Digest::SHA256.file(row['input']).hexdigest==row['sha256'] && Digest::SHA256.file(row['gzip']).hexdigest==row['gzip_sha256']
 out,err,status=Open3.capture3(env,root+'/exact-coroutine',row['gzip'],row['input'],unsetenv_others:true)
 abort row['input']+": #{out} #{err}" unless status.success? && out==row['bytes']+" bytes identical\n" && err=="meh leak report: 0 object(s) never freed (0 bytes total)\n"
 puts row['input']+': bytes identical, zero leaks'
 STDOUT.flush
end
puts 'All 22 exact coroutine streaming checks passed; original/gzip identities matched; zero leaks'
