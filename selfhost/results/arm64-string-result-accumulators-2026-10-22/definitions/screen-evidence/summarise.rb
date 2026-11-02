require 'csv'
base = File.expand_path(__dir__)
raise 'comparison incomplete' unless File.file?(base + '/COMPARE-DONE')
rows = CSV.read(base + '/compiler-pairs/samples.tsv', headers: true, col_sep: "\t")
warm = rows.select { |r| r['state']=='warm' }.group_by { |r| r['sample'] }
median = lambda { |a| a = a.sort; (a[(a.size-1)/2] + a[a.size/2])/2.0 }
pairs = warm.map do |sample, observations|
 b = observations.find { |r| r['builder']=='baseline' }; c = observations.find { |r| r['builder']=='candidate' }
 raise 'incomplete pair' unless observations.size==2 && b && c
 [Integer(sample), Float(b['wall_s']), Float(c['wall_s']), 100.0*(Float(b['wall_s'])-Float(c['wall_s']))/Float(b['wall_s'])]
end
CSV.open(base + '/paired.tsv', 'w', col_sep: "\t") do |csv|
 csv << %w[sample baseline_wall_s candidate_wall_s saving_percent]
 pairs.each { |r| csv << r }
end
puts "Median paired wall saving: #{median.call(pairs.map(&:last)).round(3)}%; range #{pairs.map(&:last).min.round(3)}..#{pairs.map(&:last).max.round(3)}%."
puts File.read(base + '/compiler-pairs/summary.tsv')
