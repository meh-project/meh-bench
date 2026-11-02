require 'open3'
require 'digest'
require 'csv'
root=File.dirname(__FILE__)
inputs=CSV.read(root+'/inputs.tsv',headers:true,col_sep:"\t")
rounds=Integer(ENV.fetch('ROUNDS','15'))
variants=%w[meh go zlib]
paths={'meh'=>root+'/production-final','go'=>root+'/comparison/go','zlib'=>root+'/comparison/zlib'}
environment=ENV.to_h.reject { |k,v| k.start_with?('MEH','BENCH_','GO') }
guards=(paths.values+Dir[root+'/comparison/*.{go,cpp}']+Dir['/Users/orb/src/meh/{stdlib,mehc}/**/*.meh']).to_h { |p| [p,Digest::SHA256.file(p).hexdigest] }
guards[File.expand_path(__FILE__)]=Digest::SHA256.file(__FILE__).hexdigest
verify=-> { guards.each { |p,h| abort "changed #{p}" unless Digest::SHA256.file(p).hexdigest==h } }
verify.call
File.write(root+'/comparison/guards.sha256',guards.map { |p,h| "#{h}  #{p}\n" }.join)
File.open(root+'/comparison/samples.tsv','w') do |f|
 f.puts "input\tround\tvariant\tns\trss_bytes"
 inputs.each do |row|
  abort 'input changed' unless Digest::SHA256.file(row['gzip']).hexdigest==row['gzip_sha256'] && Digest::SHA256.file(row['input']).hexdigest==row['sha256']
  (-2...rounds).each do |round|
   variants.rotate(round%3).each do |variant|
    output=root+'/comparison/decoded'
    stdout,stderr,status=Open3.capture3(environment,paths[variant],row['gzip'],output,unsetenv_others:true)
    m=stderr.match(/\Abench_time_ns (\d+)\nbench_peak_rss_bytes (\d+)\n\z/)
    abort "failed #{variant} #{row['input']}: #{stdout} #{stderr}" unless status.success? && m && stdout==row['bytes']+"\n"
    abort 'invalid metrics/output' unless m[1].to_i>0 && m[2].to_i>0 && Digest::SHA256.file(output).hexdigest==row['sha256']
    f.puts [row['input'],round,variant,m[1],m[2]].join("\t") if round>=0
    f.flush
   end
  end
  puts row['input']; STDOUT.flush
 end
end
verify.call
puts 'comparison guards ok; every output identical'
