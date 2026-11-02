require 'open3'
require 'digest'
# Keep workload defaults and disable inherited optional runtime controls.
ENV.keys.grep(/\A(?:MEH_|BENCH_)/).each { |key| ENV.delete(key) }
root, control, candidate, destination = ARGV
pair_count = Integer(ENV.fetch('PAIR_COUNT', '11'))
selected = ENV.fetch('CONFIGS', '').split(',')
variants = ENV.fetch('VARIANTS', '').split(',')
Dir.mkdir(destination)
root = File.expand_path(root)
binaries = %w[fanout spawnlocal pingpong select].flat_map { |name| [control, candidate, "llvm"].map { |variant| "#{root}/#{variant}-#{name}" } }
hashes = binaries.to_h { |path| [path, Digest::SHA256.file(path).hexdigest] }
File.write("#{destination}/binaries.sha256", hashes.map { |path, hash| "#{hash}  #{path}\n" }.join)
File.open("#{destination}/samples.tsv", 'w') do |file|
 file.puts "workload\tworkers\trepeat\tvariant\ttime_ns\tpeak_rss_bytes"
 [1, 10].each do |workers|
  1.upto(pair_count) do |repeat|
   order = variants.empty? ? [control, candidate, "llvm"] : variants.dup; order.reverse! if repeat.even?
   %w[fanout spawnlocal pingpong select].each do |name|
    next unless selected.empty? || selected.include?("#{name}:#{workers}")
    order.each do |variant|
     out, error, status = Open3.capture3({'MEHPROCS'=>workers.to_s, 'MEH_PROFILE'=>nil, 'MEH_LEAK'=>nil, 'MEH_CORO_STATS'=>nil, 'MEH_ARENA_SIZE'=>nil, 'MEH_ARENA'=>nil, 'BENCH_TASKS'=>nil, 'MEH_WORKERS'=>nil, 'MEH_STACK_SIZE'=>nil, 'MEH_STACK_LIMIT'=>nil, 'MEH_CORO_TRACE'=>nil, 'MEH_MEMORY_STATS'=>nil, 'MEH_CORO_SECRECY'=>nil}, 'perl', '-e', 'alarm shift; exec @ARGV', '60', "#{root}/#{variant}-#{name}")
     log = "#{destination}/#{name}-#{workers}-#{repeat}-#{variant}"
     File.write("#{log}.stdout", out); File.write("#{log}.stderr", error)
     abort "#{log}: #{status}: #{error}" unless status.success? && error.empty?
     timing = out.scan(/^bench_time_ns (\d+)$/).flatten
     memory = out.scan(/^bench_peak_rss_bytes (\d+)$/).flatten
     abort "invalid metrics #{log}" unless timing.length == 1 && memory.length == 1
     file.puts [name, workers, repeat, variant, timing.first, memory.first].join("\t"); file.flush
    end
   end
  end
 end
end
hashes.each { |path, hash| abort "binary changed: #{path}" unless Digest::SHA256.file(path).hexdigest == hash }
rows = File.readlines("#{destination}/samples.tsv").drop(1).map { |row| row.chomp.split("\t") }
File.open("#{destination}/summary.tsv", 'w') do |file|
 file.puts "workload\tworkers\tvariant\tmedian_ns\tp95_ns\tpeak_rss_bytes"
 rows.group_by { |row| [row[0], row[1], row[3]] }.each do |key, group|
  times = group.map { |row| row[4].to_i }.sort
  file.puts (key + [times[times.length / 2], times[(times.length * 0.95).ceil - 1], group.map { |row| row[5].to_i }.max]).join("\t")
 end
end
puts File.read("#{destination}/summary.tsv")
