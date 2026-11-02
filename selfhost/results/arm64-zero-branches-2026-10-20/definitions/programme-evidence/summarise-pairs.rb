require 'csv'
kind, path, samples_text, batches_text = ARGV
raise 'usage: summarise-pairs.rb compiler|runtime INPUT SAMPLES [BATCHES=5]' unless %w[compiler runtime].include?(kind) && path && samples_text && ARGV.size <= 4
samples = Integer(samples_text)
raise 'positive sample count required' unless samples > 0
batches = Integer(batches_text || '5')
raise 'positive batch count required' unless batches > 0
rows = CSV.read(path, headers: true, col_sep: "\t")
if kind == 'compiler'
 rows = rows.select { |r| r.fetch('state') == 'warm' }.map { |r|
  {'fixture'=>'compiler', 'backend'=>r.fetch('builder'), 'sample'=>r.fetch('sample'),
   'wall'=>r.fetch('wall_s'), 'rss'=>r.fetch('peak_rss_bytes')}
 }
 labels = %w[baseline candidate]
else
 rows = rows.map { |r|
  raise 'failed or unexpected runtime batch' unless r.fetch('status') == '0' && r.fetch('batch_count') == batches.to_s
  {'fixture'=>r.fetch('fixture'), 'backend'=>r.fetch('backend'), 'sample'=>r.fetch('sample'),
   'wall'=>r.fetch('wall_s_per_run'), 'rss'=>r.fetch('maxrss_bytes')}
 }
 labels = %w[baseline-direct darwin-arm64 llvm]
end
raise 'empty measurement cohort' if rows.empty?
if kind == "runtime"
 expected = File.readlines(File.join(File.dirname(File.dirname(path)), "fixtures.txt")).map(&:strip).reject(&:empty?).sort
 raise "fixture inventory mismatch" unless rows.map { |r| r.fetch("fixture") }.uniq.sort == expected
end
def median(values)
 ordered = values.sort
 (ordered[(ordered.size - 1) / 2] + ordered[ordered.size / 2]) / 2.0
end
output = [%w[fixture samples baseline_median_s candidate_median_s llvm_median_s paired_median_change_pct paired_p025_pct paired_p975_pct baseline_min_s baseline_max_s candidate_min_s candidate_max_s baseline_median_rss_bytes candidate_median_rss_bytes].join("\t")]
rows.group_by { |r| r.fetch('fixture') }.sort.each do |fixture, records|
 groups = records.group_by { |r| r.fetch('backend') }
 raise "configuration mismatch: #{fixture}" unless groups.keys.sort == labels.sort
 labels.each do |label|
  group = groups.fetch(label)
  raise "missing, duplicate or extra samples: #{fixture}/#{label}" unless group.map { |r| Integer(r.fetch('sample')) }.sort == (1..samples).to_a
  group.each do |r|
   wall = Float(r.fetch('wall')); rss = Integer(r.fetch('rss'))
   raise 'invalid wall/RSS observation' unless wall.finite? && wall > 0 && rss > 0
  end
 end
 base = groups.fetch(labels[0]).sort_by { |r| Integer(r.fetch('sample')) }
 cand = groups.fetch(labels[1]).sort_by { |r| Integer(r.fetch('sample')) }
 b = base.map { |r| Float(r.fetch('wall')) }; c = cand.map { |r| Float(r.fetch('wall')) }
 changes = b.zip(c).map { |before, after| 100.0 * (after / before - 1) }
 rng = Random.new(20261019)
 bootstrap = Array.new(10000) { median(Array.new(samples) { changes[rng.rand(samples)] }) }.sort
 llvm = kind == 'runtime' ? median(groups.fetch('llvm').map { |r| Float(r.fetch('wall')) }) : nil
 values = [fixture, samples, median(b), median(c), llvm, median(changes), bootstrap[249], bootstrap[9749],
  b.min,b.max,c.min,c.max,median(base.map { |r| Integer(r.fetch('rss')) }),median(cand.map { |r| Integer(r.fetch('rss')) })]
 output << values.map { |v| v.nil? ? 'unavailable' : (v.is_a?(Float) ? format('%.9f',v) : v.to_s) }.join("\t")
end
puts output
