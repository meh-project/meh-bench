require 'csv'
require 'open3'
require 'digest'
root=File.dirname(__FILE__)
inputs=CSV.read('/tmp/meh-inflate-lookups-20261018/inputs.tsv',headers:true,col_sep:"\t").select { |r| r['input'].start_with?('/tmp/meh-compression-audit/') }
inputs=inputs.select { |r| r['input'].match?(Regexp.new(ENV['INPUT_FILTER'])) } if ENV['INPUT_FILTER']
prefix=ENV.fetch('RESULT','confirmed')
rounds=Integer(ENV.fetch('ROUNDS','75'))
variants=%w[file control memory direct32 direct64 direct256 copy count]
env=ENV.to_h.reject { |k,v| k.start_with?('MEH','BENCH_','GO') }
paths=Dir['/Users/orb/src/meh/{stdlib,mehc}/**/*.meh']+%w[audit main.meh copy.c measure.rb].map { |f| root+'/'+f }
guard=paths.to_h { |p| [p,Digest::SHA256.file(p).hexdigest] }
File.write(root+'/'+prefix+'-guards.sha256',guard.map { |p,h| "#{h}  #{p}\n" }.join)
verify=-> { guard.each { |p,h| abort "changed: #{p}" unless Digest::SHA256.file(p).hexdigest==h } }
verify.call
File.open(root+'/'+prefix+'-samples.tsv','w') do |f|
 f.puts "input\tround\tvariant\tns\trss_bytes\tsource_calls\tsource_bytes"
 inputs.each do |row|
  abort 'input changed' unless Digest::SHA256.file(row['gzip']).hexdigest==row['gzip_sha256']
  (-2...rounds).each do |round|
   variants.rotate(round%variants.length).each do |v|
    mode=(v=='control' ? 'file' : v)
    out,err,status=Open3.capture3(env,root+'/audit',mode,row['gzip'],unsetenv_others:true)
    m=err.match(/\Abench_time_ns (\d+)\nbench_peak_rss_bytes (\d+)\nsource_calls (\d+) source_bytes (\d+)\n\z/)
    expected=(mode=='copy' ? File.size(row['gzip']) : row['bytes'].to_i)
    abort "#{v} failed: #{out} #{err}" unless status.success? && out==expected.to_s+"\n" && m && m[1].to_i>0 && m[2].to_i>0
    abort 'counted bytes differ' if mode=='count' && m[4].to_i!=File.size(row['gzip'])
    f.puts [row['input'],round,v,*m.captures].join("\t") if round>=0
    f.flush
   end
  end
  puts row['input']; STDOUT.flush
 end
end
verify.call
puts 'source, input, byte-count and checksum guards passed'
