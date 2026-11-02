require 'csv'

def process_components(records, compiler_pid)
 result = Array.new(8, 0)
 records.each do |pid, bytes, command|
  result[1] += bytes
  if pid == compiler_pid
   result[0] = bytes
   next
  end
  result[7] += 1
  case command
  when /(?:\A|\/)opt\z/, '(opt)'
   result[2] += bytes
  when /(?:\A|\/)llc\z/, '(llc)'
   result[3] += bytes
   result[4] = [result[4], bytes].max
   result[5] += 1
  else
   result[6] += bytes
  end
 end
 result
end

fixture = [[1,100,'builder'], [2,200,'/tools/llc'], [3,300,'opt'], [4,400,'(llc)'], [5,50,'sh'], [6,0,'<defunct>']]
raise 'component fixture failed' unless process_components(fixture, 1) == [100,1050,300,600,400,2,50,5]
puts 'Path, short-name, parenthesised-name and defunct component fixture passed'
exit if ARGV == ['--self-test']

base = '/tmp/meh-arm64-resume-20261019/llvm-job-limit'
summary = ["variant\tsamples\tcompiler_peak_rss_bytes\ttree_peak_rss_bytes\topt_peak_rss_bytes\tllc_sum_peak_rss_bytes\tllc_single_peak_rss_bytes\tmax_observed_llc_count\tother_children_peak_rss_bytes"]
peaks = ["variant\telapsed_ns\tcompiler_rss_bytes\ttree_rss_bytes\topt_rss_bytes\tllc_sum_rss_bytes\tllc_max_rss_bytes\tllc_count\tother_child_rss_bytes\tchild_count"]
variants = %w[profile-default profile-four-jobs]
variants.each do |variant|
 dir = base + '/' + variant
 raise "incomplete profile: #{variant}" unless File.file?(dir + '/DONE')
 started = Integer(File.read(dir + '/started-unix-ns'))
 compiler_pid = Integer(File.read(dir + '/compiler.pid'))
 groups = Hash.new { |h, k| h[k] = [] }
 CSV.foreach(dir + '/processes.tsv', headers:true, col_sep:"\t") do |r|
  elapsed = Integer(r['unix_ns']) - started
  groups[elapsed] << [Integer(r['pid']), Integer(r['rss_bytes']), r['command']]
 end
 extract_peak = 0
groups.each_value do |records|
 extracts = records.count { |pid, bytes, command| command.match?(/(?:\A|\/)llvm-extract\z/) || command == '(llvm-extract)' }
 extract_peak = [extract_peak, extracts].max
end
limit = variant == 'profile-four-jobs' ? 4 : 10
raise 'extract concurrency exceeded limit' unless extract_peak > 0 && extract_peak <= limit
File.write(dir + '/extract-concurrency.txt', extract_peak.to_s + "\n")
rows = CSV.read(dir + '/rss.tsv', headers:true, col_sep:"\t").map do |r|

  original = r.fields.map { |v| Integer(v) }
  elapsed = original[0]
  components = process_components(groups.fetch(elapsed, []), compiler_pid)
  raise 'tree/compiler/child count changed during classification' unless components[0] == original[1] && components[1] == original[2] && components[7] == original[8]
  raise 'component sum mismatch' unless components[1] == components[0] + components[2] + components[3] + components[6]
  [elapsed, *components]
 end
 raise 'no process rows' if rows.empty?
 maxima = (1..7).map { |column| rows.map { |r| r[column] }.max }
 raise 'compiler/opt/llc not observed' unless [maxima[0],maxima[2],maxima[3],maxima[5]].all? { |v| v > 0 }
 limit = variant == 'profile-four-jobs' ? 4 : 10
 raise 'excess codegen workers' unless maxima[5] <= limit
 summary << [variant, rows.length, *maxima].join("\t")
 peaks << [variant, *rows.max_by { |r| r[2] }].join("\t")
end
File.write(base + '/classified-component-summary.tsv', summary.join("\n") + "\n")
File.write(base + '/classified-tree-peak-comparison.tsv', peaks.join("\n") + "\n")
puts summary.join("\n"), peaks.join("\n")
