require 'open3'
require 'digest'
root = '/tmp/meh-clz-code-index-20261018'
inputs = Dir['/tmp/meh-compression-audit/{mixed,text,source,random}.input'].sort + Dir['/tmp/meh-compression-corpora/inputs/**/*'].select { |f| File.file?(f) }.sort
inputs.select! { |path| path.match?(/haru-to-shura|xargs|source.input|random.input/) }
variants = %w[baseline distance both]
File.open("#{root}/confirmation-samples.tsv", 'w') do |raw|
 raw.puts "input\tround\tvariant\tns\trss_bytes\toutput_bytes"
 File.open("#{root}/confirmation-summary.tsv", 'w') do |summary|
  summary.puts "input\tvariant\tmedian_ns\tchange_pct\tp95_ns\tmedian_rss_bytes\tmax_rss_bytes"
  inputs.each do |input|
   samples = variants.to_h { |v| [v, []] }
   hashes = []
   (-2...51).each do |round|
    variants.rotate(round % variants.length).each do |variant|
     output = "#{root}/#{variant}.gz"
     stdout, stderr, status = Open3.capture3("#{root}/#{variant}/compress", input, output)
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
   baseline = samples.fetch('baseline').map(&:first).sort[25]
   samples.each do |variant, values|
    ns = values.map(&:first).sort
    rss = values.map(&:last).sort
    line = [input, variant, ns[25], ((ns[25].to_f/baseline-1)*100).round(2), ns[48], rss[25], rss[-1]].join("\t")
    summary.puts line
    summary.flush
    puts line
   end
  end
 end
end
