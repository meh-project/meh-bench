require 'csv'
require 'digest'
require 'fileutils'
require 'open3'
base = File.expand_path(__dir__)
root = File.expand_path('../../..', base)
cell = base + '/cold-pairs'
raise 'cold cohort incomplete' unless File.file?(cell + '/DONE')
rows = CSV.read(cell + '/samples.tsv', headers: true, col_sep: "\t")
raise 'cold shape' unless rows.size == 30 && rows.all? { |row| row['state'] == 'cold' }
roles = %w[baseline candidate]
(1..15).each do |sample|
 pair = rows.select { |row| row['sample'] == sample.to_s }
 raise 'pair roles' unless pair.map { |row| row['builder'] }.sort == roles.sort
 raise 'pair verification absent' unless File.file?(cell + '/PAIR-' + sample.to_s + '-DONE')
end
raise 'compiler sizes' unless rows.map { |row| row['executable_bytes'] }.uniq == ['8973984']
metrics = %w[wall_s user_s system_s peak_rss_bytes]
CSV.open(cell + '/paired-input.tsv', 'w', col_sep: "\t") do |out|
 out << %w[input round variant ns]
 rows.each do |row|
  metrics.each { |metric| out << [metric, row['sample'], row['builder'], row.fetch(metric)] }
 end
end
stats = root + '/bench/gzip/results/overlap-unroll-2026-10-18/definitions/evidence/paired-stats.rb'
raise 'paired statistics helper changed' unless Digest::SHA256.file(stats).hexdigest == 'eee8a5f22f02992b27129744fff1209186744a87fd16b3de2ac0b67da1cc9dd3'
text, errors, status = Open3.capture3('ruby', stats, cell + '/paired-input.tsv', 'candidate')
raise errors unless status.success?
File.write(cell + '/paired-summary.tsv', text)
median = lambda { |values| values.sort[values.size / 2] }
CSV.open(cell + '/summary.tsv', 'w', col_sep: "\t") do |out|
 out << ['role', 'samples', *metrics.map { |m| 'median_' + m }, 'output_bytes']
 roles.each do |role|
  selected = rows.select { |row| row['builder'] == role }
  out << [role, selected.size, *metrics.map { |m| median.call(selected.map { |r| Float(r.fetch(m)) }) }, 8973984]
 end
end
File.write(cell + '/statistics.sha256', Digest::SHA256.file(stats).hexdigest + '  ' + stats + "\n" + Digest::SHA256.file(__FILE__).hexdigest + '  ' + __FILE__ + "\n")
report = root + '/bench/selfhost/results/arm64-runtime-input-cache-2026-10-22/cold-confirmation'
%w[samples.tsv paired-input.tsv paired-summary.tsv summary.tsv statistics.sha256 tools.sha256 builders.sha256 sources.sha256 policy host revision normalised-hashes.tsv].each do |name|
 FileUtils.cp(cell + '/' + name, report + '/' + name)
end
puts File.read(cell + '/summary.tsv')
puts text
