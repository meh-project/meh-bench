require 'csv'
require 'open3'
require 'digest'
root=File.dirname(__FILE__)
inputs=CSV.read('/tmp/meh-inflate-lookups-20261018/inputs.tsv',headers:true,col_sep:"\t")
rounds=Integer(ENV.fetch('ROUNDS','15'))
variants=%w[meh go zlib]
env=ENV.to_h.reject { |k,v| k.start_with?('MEH','BENCH_','GO') }
paths=Dir['/Users/orb/src/meh/{stdlib,mehc}/**/*.meh']+Dir['/Users/orb/src/meh/bench/gzip/compare/{meh,go,cpp}/**/*.{meh,go,cpp}']+[__FILE__]+variants.map { |v| root+'/'+v }
guard=paths.to_h { |p| [p,Digest::SHA256.file(p).hexdigest] }
File.write(root+'/comparison-guards.sha256',guard.map { |p,h| "#{h}  #{p}\n" }.join)
verify=-> { guard.each { |p,h| abort "changed: #{p}" unless Digest::SHA256.file(p).hexdigest==h } }
verify.call
File.open(root+'/comparison-samples.tsv','w') do |f|
 f.puts "input\tround\tvariant\tns\trss_bytes"
 inputs.each do |row|
  abort 'input changed' unless Digest::SHA256.file(row['gzip']).hexdigest==row['gzip_sha256']
  (-2...rounds).each do |round|
   variants.rotate(round%variants.length).each do |v|
    out,err,status=Open3.capture3(env,root+'/'+v,row['gzip'],unsetenv_others:true)
    m=err.match(/\Abench_time_ns (\d+)\nbench_peak_rss_bytes (\d+)\n\z/)
    abort "#{v} failed: #{out} #{err}" unless status.success? && out==row['bytes']+"\n" && m && m[1].to_i>0 && m[2].to_i>0
    f.puts [row['input'],round,v,*m.captures].join("\t") if round>=0
    f.flush
   end
  end
  puts row['input']; STDOUT.flush
 end
end
verify.call
puts 'comparison source, input, byte-count and checksum guards passed'
