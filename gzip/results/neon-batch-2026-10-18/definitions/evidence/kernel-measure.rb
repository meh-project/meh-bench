require 'open3'; require 'csv'
root=File.dirname(__FILE__)
cases=[[8,-1,64],[16,-1,64],[258,-1,64],[258,4,64],[258,127,64],[258,-1,1]]
variants=%w[c64 wordbatch neonbatch neonprefix]
environment=ENV.to_h.reject { |k,_| k.start_with?('MEH','BENCH_','GO') }
File.open("#{root}/kernel-samples.tsv",'w') do |raw|
 raw.puts "limit\tmismatch\tdistance\tround\tvariant\tns\tchecksum"
 cases.each do |limit,mismatch,distance|
  (-2...15).each do |round|
   (0...4).to_a.rotate(round%4).each do |mode|
    out,err,status=Open3.capture3(environment,"#{root}/kernel",mode.to_s,limit.to_s,mismatch.to_s,distance.to_s,unsetenv_others:true)
    m=out.match(/\Akernel_time_ns (\d+)\nkernel_checksum (\d+)\n\z/)
    abort "#{out} #{err}" unless status.success? && err.empty? && m
    raw.puts [limit,mismatch,distance,round,variants[mode],m[1],m[2]].join("\t") if round>=0
    raw.flush
   end
  end
 end
end
rows=CSV.read("#{root}/kernel-samples.tsv",headers:true,col_sep:"\t")
File.open("#{root}/kernel-summary.tsv",'w') do |file|
 file.puts "limit\tmismatch\tdistance\tvariant\tmedian_ns\tp95_ns"
 rows.group_by { |r| [r['limit'],r['mismatch'],r['distance'],r['variant']] }.each do |key,data|
  values=data.map { |r| r['ns'].to_i }.sort
  file.puts [*key,values[values.length/2],values[(values.length*0.95).ceil-1]].join("\t")
 end
end
puts File.read("#{root}/kernel-summary.tsv")
