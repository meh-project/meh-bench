require 'open3'
root = '/tmp/meh-clz-code-index-20261018'
samples = {'baseline' => [], 'candidate' => []}
environment = ENV.to_h.reject { |key, _| key.start_with?('MEH_', 'BENCH_') }
File.open("#{root}/final-micro/samples.tsv", 'w') do |raw|
 raw.puts "round\tvariant\tns\trss_bytes"
 (-2...51).each do |round|
  order = round.even? ? samples.keys : samples.keys.reverse
  order.each do |variant|
   stdout, stderr, status = Open3.capture3(environment, "#{root}/final-micro/#{variant}", unsetenv_others: true)
   abort "#{variant}: #{stdout} #{stderr}" unless status.success? && stderr.empty?
   lines = stdout.lines.map(&:strip)
   abort stdout unless lines.length == 3 && lines[0] == 'clz math 8000000 -> 1460015198'
   ns = lines[1][/\Abench_time_ns (\d+)\z/, 1].to_i
   rss = lines[2][/\Abench_peak_rss_bytes (\d+)\z/, 1].to_i
   abort stdout unless ns > 0 && rss > 0
   if round >= 0
    samples[variant] << [ns, rss]
    raw.puts [round, variant, ns, rss].join("\t")
    raw.flush
   end
  end
 end
end
File.open("#{root}/final-micro/summary.tsv", 'w') do |out|
 out.puts "variant\tmedian_ns\tp95_ns\tmedian_rss_bytes\tmax_rss_bytes"
 samples.each do |variant, values|
  ns = values.map(&:first).sort
  rss = values.map(&:last).sort
  line = [variant, ns[25], ns[48], rss[25], rss[-1]].join("\t")
  out.puts line
  puts line
 end
end
