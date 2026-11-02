require 'csv'
root = File.dirname(__FILE__)
rounds = Integer(ENV.fetch('ROUNDS', '75'))
rows = CSV.read(root + '/random-comparison-samples.tsv', headers: true, col_sep: "\t")
def median(values); values.sort[values.length / 2]; end
File.open(root + '/random-comparison-summary.tsv', 'w') do |file|
	file.puts "operation\timplementation\tmedian_ns\tp95_ns\tmedian_rss_bytes\tmax_rss_bytes\toutput_bytes"
	rows.group_by { |row| [row['operation'], row['implementation']] }.each do |key, data|
		abort 'wrong sample count' unless data.length == rounds && data.map { |row| row['round'] }.uniq.length == rounds
		ns = data.map { |row| row['ns'].to_i }.sort
		rss = data.map { |row| row['rss_bytes'].to_i }.sort
		sizes = data.map { |row| row['output_bytes'] }.uniq
		abort 'unstable output size' unless sizes.length == 1
		file.puts (key + [median(ns), ns[(rounds * 0.95).ceil - 1], median(rss), rss.last, sizes.first]).join("\t")
	end
end
random = Random.new(20261018)
File.open(root + '/random-comparison-paired.tsv', 'w') do |file|
	file.puts "operation\treference\tmeh_median_ns\treference_median_ns\tmedian_ratio\tpaired_ratio\tpaired_low95_ratio\tpaired_high95_ratio\tpairs"
	rows.group_by { |row| row['operation'] }.each do |operation, data|
		%w[go zlib].each do |reference|
			pairs = data.group_by { |row| row['round'] }.values.map do |cohort|
				abort 'incomplete cohort' unless cohort.length == 3
				%w[meh].concat([reference]).map { |name| cohort.find { |row| row['implementation'] == name }['ns'].to_i }
			end
			ratios = pairs.map { |meh, other| meh.to_f / other }
			boots = Array.new(10000) { median(Array.new(rounds) { ratios[random.rand(rounds)] }) }.sort
			meh, other = median(pairs.map(&:first)), median(pairs.map(&:last))
			file.puts [operation, reference, meh, other, meh.to_f / other, median(ratios), boots[250], boots[9749], rounds].join("\t")
		end
	end
end
puts File.read(root + '/random-comparison-summary.tsv')
puts File.read(root + '/random-comparison-paired.tsv')
