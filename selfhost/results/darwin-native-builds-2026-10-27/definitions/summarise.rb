require 'csv'
input = ARGV.fetch(0)
rows = CSV.read(input, headers: true, col_sep: "\t")
abort 'expected 28 completed measurements' unless rows.length == 28
columns = %w[total_s runtime_s stdlib_s compiler_and_controller_s]
seen = {}
rows.each do |row|
 key = [Integer(row['pair']), row['mode'], row['cache']]
 abort "invalid/duplicate cell #{key.inspect}" unless (1..7).include?(key[0]) && %w[static dynamic].include?(key[1]) && %w[cold warm].include?(key[2]) && !seen[key]
 seen[key] = true
 values = columns.map { |name| Float(row[name]) }
 abort 'invalid timing' unless values.all? { |value| value.finite? && value >= 0 }
 abort 'component total mismatch' unless (values[0] - values.drop(1).sum).abs <= 0.002
 abort 'unexpected static stdlib artefact' if key[1] == 'static' && values[2] != 0
 expected_hit = key[1] == 'dynamic' && key[2] == 'warm' ? '1' : '0'
 abort 'unexpected executable cache behaviour' unless row['compiler_cached'] == expected_hit
end
puts '| Build | Cache | Total | Runtime | Standard library | Compiler + controller |'
puts '| --- | --- | ---: | ---: | ---: | ---: |'
%w[static dynamic].each do |mode|
 %w[cold warm].each do |cache|
  group = rows.select { |row| row['mode'] == mode && row['cache'] == cache }
  abort 'missing measurements' unless group.length == 7
  medians = columns.map { |name| group.map { |row| Float(row[name]) }.sort[3] }
  standard = mode == 'static' ? 'Embedded' : format('%.2f s', medians[2])
  puts "| #{mode.capitalize} | #{cache.capitalize} | #{format('%.2f s', medians[0])} | #{format('%.2f s', medians[1])} | #{standard} | #{format('%.2f s', medians[3])} |"
 end
end
puts
puts 'Seven samples per cell. Component medians are independent and may not sum to the total median.'
puts
puts '| Build | Cache | Total range |'
puts '| --- | --- | ---: |'
%w[static dynamic].each do |mode|
 %w[cold warm].each do |cache|
  values = rows.select { |row| row['mode'] == mode && row['cache'] == cache }.map { |row| Float(row['total_s']) }
  puts "| #{mode.capitalize} | #{cache.capitalize} | #{format('%.2f–%.2f s', values.min, values.max)} |"
 end
end
