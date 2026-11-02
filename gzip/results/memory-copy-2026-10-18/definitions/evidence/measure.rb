require 'open3'
require 'digest'
require 'csv'
root=File.dirname(__FILE__)
inputs=CSV.read(root+'/inputs.tsv',headers:true,col_sep:"\t")
inputs=inputs.select { |r| r['input'].match?(Regexp.new(ENV['INPUT_FILTER'])) } if ENV['INPUT_FILTER']
rounds=Integer(ENV.fetch('ROUNDS','15')); prefix=ENV.fetch('RESULT','pilot')
variants=%w[baseline candidate control]; candidate=ENV.fetch('CANDIDATE','tables')
baseline=ENV.fetch('BASELINE','baseline')
environment=ENV.to_h.reject { |k,v| k.start_with?('MEH','BENCH_','GO') }
environment['MEHPROCS']=ENV.fetch('WORKERS','1') if ENV['COROUTINE']=='1'
source_paths=Dir['/Users/orb/src/meh/{mehc,stdlib}/**/*.meh']+Dir[root+'/stdlib/**/*.meh']+[baseline,candidate].map { |v| root+'/'+v }
source_paths += [File.expand_path(__FILE__), root+'/coroutine/main.meh',
 '/Users/orb/src/meh/bench/gzip/compare/meh/decompress.meh',
 '/tmp/meh-auto-inline-20261018/hygienic/fixpoint/third']
guards=source_paths.to_h { |p| [p,Digest::SHA256.file(p).hexdigest] }
verify=-> { guards.each { |p,h| abort "changed #{p}" unless Digest::SHA256.file(p).hexdigest==h } }
verify.call
File.write(root+"/#{prefix}-config.txt", "baseline=#{baseline}\ncandidate=#{candidate}\nrounds=#{rounds}\ninputs=#{inputs.length}\ncoroutine=#{ENV['COROUTINE']=='1'}\nworkers=#{environment['MEHPROCS']}\n")
File.write(root+"/#{prefix}-sources.sha256",guards.map { |p,h| "#{h}  #{p}\n" }.join)
File.open(root+"/#{prefix}-samples.tsv",'w') do |f|
 f.puts "input\tround\tvariant\tns\trss_bytes"
 inputs.each do |row|
  abort 'input changed' unless Digest::SHA256.file(row['gzip']).hexdigest==row['gzip_sha256'] && Digest::SHA256.file(row['input']).hexdigest==row['sha256']
  (-2...rounds).each do |round|
   variants.rotate(round%3).each do |variant|
    executable=root+'/'+(variant=='candidate' ? candidate : baseline)
    output=root+'/decoded'
    stdout,stderr,status=Open3.capture3(environment,executable,row['gzip'],output,unsetenv_others:true)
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
puts 'guards ok; every output identical'
