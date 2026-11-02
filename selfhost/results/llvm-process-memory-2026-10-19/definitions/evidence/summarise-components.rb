require 'csv'
base = '/tmp/meh-arm64-resume-20261019/llvm-memory-probe'
summary = ["variant\tsamples\tcompiler_peak_rss_bytes\ttree_peak_rss_bytes\topt_peak_rss_bytes\tllc_sum_peak_rss_bytes\tllc_single_peak_rss_bytes\tmax_observed_llc_count\tother_children_peak_rss_bytes"]
peaks = ["variant\telapsed_ns\tcompiler_rss_bytes\ttree_rss_bytes\topt_rss_bytes\tllc_sum_rss_bytes\tllc_max_rss_bytes\tllc_count\tother_child_rss_bytes\tchild_count"]
%w[before after].each do |variant|
 dir = base + '/ten-workers-' + variant
 raise "incomplete profile: #{variant}" unless File.file?(dir + '/DONE')
 rows = CSV.read(dir + '/rss.tsv', headers: true, col_sep: "\t").map do |row|
  values = row.fields.map { |v| Integer(v) }
  raise 'malformed row' unless values.length == 9 && values.all? { |v| v >= 0 }
  values
 end
 raise 'empty profile' if rows.empty?
 maxima = (1..7).map { |column| rows.map { |r| r[column] }.max }
 raise 'compiler/tree not observed' unless maxima[0] > 0 && maxima[1] >= maxima[0]
 raise 'opt/llc not observed' unless maxima[2] > 0 && maxima[3] > 0 && maxima[5] > 0
 rows.each do |r|
  raise 'component accounting mismatch' unless r[2] == r[1] + r[3] + r[4] + r[7]
  raise 'worker accounting mismatch' unless r[4] >= r[5] && r[6] <= 10
 end
 summary << [variant, rows.length, *maxima].join("\t")
 peaks << [variant, *rows.max_by { |r| r[2] }].join("\t")
end
File.write(base + '/component-summary.tsv', summary.join("\n") + "\n")
File.write(base + '/tree-peak-comparison.tsv', peaks.join("\n") + "\n")
puts summary.join("\n"), peaks.join("\n")
