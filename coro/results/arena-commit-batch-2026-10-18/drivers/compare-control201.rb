require 'csv'
base=File.dirname(__FILE__)
rows=CSV.read(base+'/control201/samples.tsv',headers:true,col_sep:"\t").map(&:to_h)
rng=Random.new(20261018)
CSV.open(base+'/control201/summary.tsv','w',col_sep:"\t") do |out|
 out << %w[fixture count workers baseline_ms candidate_ms change_percent control_a_ms control_b_ms control_change_percent paired_median_change_percent paired_bootstrap_low_percent paired_bootstrap_high_percent]
 rows.group_by { |r| %w[fixture count workers].map { |k| r[k] } }.sort.each do |key,rs|
  groups=rs.group_by { |r| r['variant'] }
  med={}
  groups.each do |variant,vs|
   raise 'incomplete control group' unless vs.size==201 && vs.map { |r| Integer(r['sample']) }.sort==(1..201).to_a
   med[variant]=vs.map { |r| Integer(r['elapsed_ns'])/1e6 }.sort[100]
  end
  b=groups['baseline'].to_h { |r| [r['sample'],Integer(r['elapsed_ns']).to_f] }
  ratios=groups['candidate'].map { |r| Integer(r['elapsed_ns'])/b.fetch(r['sample'])-1 }
  boot=Array.new(4000) { Array.new(201) { ratios[rng.rand(201)] }.sort[100] }.sort
  out << key+[med['baseline'],med['candidate'],(med['candidate']/med['baseline']-1)*100,med['control_a'],med['control_b'],(med['control_b']/med['control_a']-1)*100,ratios.sort[100]*100,boot[99]*100,boot[3899]*100].map { |v| format('%.3f',v) }
 end
end
