require 'open3'
require 'digest'
root = '/tmp/meh-match-word-tail-20261018'
inputs = Dir["#{root}/period*.input"] + ['/tmp/meh-compression-corpora/inputs/canterbury/ptt5', '/tmp/meh-compression-corpora/inputs/canterbury/kennedy.xls', '/tmp/meh-compression-corpora/inputs/canterbury/lcet10.txt', '/tmp/meh-compression-audit/random.input']
File.open("#{root}/confirmation-samples.tsv", 'w') do |raw|
 raw.puts "input\tround\tvariant\tns\trss_bytes\toutput_bytes"
 File.open("#{root}/confirmation-summary.tsv", 'w') do |summary|
  summary.puts "input\tbaseline_ns\tcandidate_ns\tchange_pct\tbaseline_p95\tcandidate_p95\tbaseline_rss\tcandidate_rss"
  inputs.each do |input|
   samples = {'baseline'=>[], 'candidate'=>[]}
   hashes = []
   (-2...51).each do |round|
    order = round.even? ? samples.keys : samples.keys.reverse
    order.each do |variant|
     output = "#{root}/#{variant}.gz"
     stdout, stderr, status = Open3.capture3("#{root}/#{variant}", input, output)
     abort "#{input} #{variant}: #{stdout} #{stderr}" unless status.success?
     ns = stderr[/bench_time_ns (\d+)/, 1].to_i
     rss = stderr[/bench_peak_rss_bytes (\d+)/, 1].to_i
     abort 'missing measurements' unless ns > 0 && rss > 0
     hashes << Digest::SHA256.file(output).hexdigest
     if round == -2
      decoded, err, decoded_status = Open3.capture3('gzip', '-cd', output)
      abort "decode: #{err}" unless decoded_status.success? && decoded.b == File.binread(input)
     end
     if round >= 0
      samples[variant] << [ns, rss]
      raw.puts [input, round, variant, ns, rss, File.size(output)].join("\t")
      raw.flush
     end
    end
   end
   abort "outputs differ: #{input}" unless hashes.uniq.length == 1
   b, c = samples.values.map { |s| s.map(&:first).sort[25] }
   tails = samples.values.map { |s| s.map(&:first).sort[48] }
   rss = samples.values.map { |s| s.map(&:last).sort[25] }
   line = [input,b,c,((c.to_f/b-1)*100).round(2),*tails,*rss].join("\t")
   summary.puts line
   summary.flush
   puts line
  end
 end
end
