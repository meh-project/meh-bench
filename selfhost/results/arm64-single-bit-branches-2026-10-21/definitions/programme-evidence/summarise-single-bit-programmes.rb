require 'csv'
work = '/tmp/meh-arm64-resume-20261020/bloat-review/single-bit-branches'
base = "#{work}/programmes"
raise 'complete ordinary measurement cohort required' unless File.file?("#{work}/PROGRAMMES_MEASURED")
outputs = %w[programme-static-summary.tsv programme-compile-summary.tsv programme-analysis-policy]
raise 'analysis output already exists' if outputs.any? { |name| File.exist?("#{work}/#{name}") }
fixtures = File.readlines("#{base}/fixtures.txt", chomp: true)
backends = File.readlines("#{base}/backends.txt", chomp: true)
raise 'expected thirteen fixtures and three backends' unless fixtures.size == 13 &&
 fixtures.uniq.size == 13 && backends.sort == %w[baseline-direct darwin-arm64 llvm]
phase_headers = %w[phase_span_ns dependency_prep_exclusive_ns analysis_exclusive_ns reachability_ns validation_ns target_ir_inclusive_ns runtime_ir_inclusive_ns llvm_opt_partition_ns code_generation_ns assembly_ns native_sources_ns link_ns finalise_ns]
def phases(file, count)
 values = File.read(file).split.map { |value| Integer(value) }
 raise "invalid phase schema: #{file}" unless values.size == count && values.all? { |value| value >= 0 }
 values
end
def resources(file)
 text = File.read(file)
 wall = text.scan(/^\s*([0-9.]+) real\s+[0-9.]+ user\s+[0-9.]+ sys$/).flatten
 rss = text.scan(/^\s*([0-9]+)\s+maximum resident set size$/).flatten
 raise "invalid resource schema: #{file}" unless wall.size == 1 && rss.size == 1
 values = [Float(wall[0]), Integer(rss[0])]
 raise "invalid resource values: #{file}" unless values[0].finite? && values.all? { |value| value > 0 }
 values
end
def median(values)
 sorted = values.sort
 (sorted[(sorted.size - 1) / 2] + sorted[sorted.size / 2]) / 2.0
end
preparation = CSV.read("#{base}/prepare.tsv", headers: true, col_sep: "\t")
raise 'preparation inventory mismatch' unless preparation.map { |row| [row.fetch('fixture'), row.fetch('backend')] }.sort == fixtures.product(backends).sort
static_rows = preparation.map do |row|
 raise 'unsuccessful preparation' unless row.fetch('build_status') == '0' &&
  row.fetch('run_status') == '0' && row.fetch('stdout_match') == 'yes' && row.fetch('stderr_empty') == 'yes'
 cell = "#{base}/builds/#{row.fetch('fixture')}/#{row.fetch('backend')}"
 sections = File.read("#{cell}/sections.txt")
 text = sections.scan(/^__text\s+(\d+)\s+/).flatten
 total = sections.scan(/^Total\s+(\d+)\s*$/).flatten
 raise 'invalid section schema' unless text.size == 1 && total.size == 1
 wall, rss = resources("#{cell}/build.stderr")
 [row.fetch('fixture'), row.fetch('backend'), Integer(row.fetch('binary_bytes')), Integer(text[0]), Integer(total[0]), wall, rss] + phases("#{cell}/phases.tsv", phase_headers.size)
end
completion = File.read("#{base}/compile-warm/COMPLETE")
raise 'wrong compile cohort policy' unless completion.include?("samples=7\tcache=warm\trss_sampling=0")
compilation = CSV.read("#{base}/compile-warm/timings.tsv", headers: true, col_sep: "\t")
expected = fixtures.product(backends, (1..7).to_a).sort
actual = compilation.map { |row| [row.fetch('fixture'), row.fetch('backend'), Integer(row.fetch('sample'))] }.sort
raise 'compile inventory mismatch' unless actual == expected
compile_rows = compilation.group_by { |row| [row.fetch('fixture'), row.fetch('backend')] }.sort.map do |key, rows|
 observations = rows.map do |row|
  raise 'unexpected sampling/cache mode' unless row.fetch('cache') == 'warm' &&
   row.fetch('sampled_compiler_rss_bytes') == 'unavailable' && row.fetch('sampled_tree_rss_bytes') == 'unavailable'
  wall_ns = Integer(row.fetch('wall_ns'))
  raise 'invalid compile clock observation' unless wall_ns > 0
  cell = "#{base}/compile-warm/#{key[0]}/#{key[1]}/sample-#{row.fetch('sample')}"
  raise 'compiled programme output differs' unless File.binread("#{cell}/run.stdout") == File.binread("#{base}/inputs/#{key[0]}.expected") && File.zero?("#{cell}/run.stderr")
  _, rss = resources("#{cell}/stderr")
  [wall_ns, rss] + phases("#{cell}/phases.tsv", phase_headers.size)
 end
 key + [rows.size] + observations.transpose.map { |column| median(column) }
end
CSV.open("#{work}/programme-static-summary.tsv", 'w', col_sep: "\t") do |csv|
 csv << %w[fixture backend binary_bytes text_section_bytes total_section_bytes preparation_build_wall_s preparation_job_reported_maxrss_bytes] + phase_headers
 static_rows.each { |row| csv << row }
end
CSV.open("#{work}/programme-compile-summary.tsv", 'w', col_sep: "\t") do |csv|
 csv << %w[fixture backend samples median_instrumented_build_wall_ns median_job_reported_maxrss_bytes] + phase_headers.map { |name| "median_#{name}" }
 compile_rows.each { |row| csv << row }
end
File.write("#{work}/programme-analysis-policy", "Static section totals include zero-fill; file bytes, text bytes and allocated sections are distinct. Preparation uses separate initially empty dependency caches and tracing. Seven warm compilation observations per workload/backend also include phase tracing; they are diagnostics, separate from ordinary compiler-build throughput and programme runtime. Phase span, inclusive IR and exclusive components are not additive. Reported time-l job RSS is neither sampled compiler/tree residency nor programme RSS nor heap bytes. All273 compiled sample outputs/stderr were audited. No paired compile-speed inference is made from these diagnostic medians.\n")
puts "Checked #{static_rows.size} static/preparation rows and #{compilation.size} warm compilation rows; wrote per-workload diagnostic summaries"
