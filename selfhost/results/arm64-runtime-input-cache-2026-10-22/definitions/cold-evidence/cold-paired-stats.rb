require 'csv'
path = ARGV.fetch(0)
variant = ARGV.fetch(1, 'overlap')
random = Random.new(20261018)
puts "input\tpairs\tcandidate_faster\tmedian_pair_change_pct\tbootstrap_low_pct\tbootstrap_high_pct"
CSV.read(path, headers: true, col_sep: "\t").group_by { |row| row['input'] }.each do |input, rows|
	pairs = rows.group_by { |row| row['round'] }.values.map do |pair|
		baseline = pair.find { |row| row['variant'] == 'baseline' }
		candidate = pair.find { |row| row['variant'] == variant }
		abort 'incomplete pair' unless baseline && candidate && pair.size == 2
		(candidate['ns'].to_f / baseline['ns'].to_f - 1) * 100
	end
	med = pairs.sort[pairs.size / 2]
	boot = Array.new(10000) { Array.new(pairs.size) { pairs[random.rand(pairs.size)] }.sort[pairs.size / 2] }.sort
	puts [input, pairs.size, pairs.count { |change| change < 0 }, med.round(4), boot[249].round(4), boot[9749].round(4)].join("\t")
end
