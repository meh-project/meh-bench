require 'csv'
base=File.join(__dir__,'validation','workloads')
raise 'complete workload preparation required' unless File.file?(base+'/READY')
fixtures=File.readlines(base+'/fixtures.txt',chomp:true)
backends=File.readlines(base+'/backends.txt',chomp:true)
rows=CSV.read(base+'/prepare.tsv',headers:true,col_sep:"\t")
raise 'expected thirteen fixtures and all three backends' unless fixtures.length==13 && backends.sort==%w[baseline-direct darwin-arm64 llvm] && rows.length==39
raise 'workload inventory mismatch' unless rows.map { |r| [r.fetch('fixture'),r.fetch('backend')] }.sort==fixtures.product(backends).sort
phase_headers=%w[phase_span_ns dependency_prep_exclusive_ns analysis_exclusive_ns reachability_ns validation_ns target_ir_inclusive_ns runtime_ir_inclusive_ns llvm_opt_partition_ns code_generation_ns assembly_ns native_sources_ns link_ns finalise_ns]
CSV.open(File.join(__dir__,'workload-diagnostics.tsv'),'w',col_sep:"\t") do |out|
 out << %w[fixture backend binary_bytes text_section_bytes total_section_bytes diagnostic_build_wall_s timed_job_reported_maxrss_bytes]+phase_headers
 rows.each do |r|
  raise 'unsuccessful workload case' unless r.fetch('build_status')=='0' && r.fetch('run_status')=='0' && r.fetch('stdout_match')=='yes' && r.fetch('stderr_empty')=='yes'
  dir=File.join(base,'builds',r.fetch('fixture'),r.fetch('backend'))
  phases=File.read(dir+'/phases.tsv').split.map { |n| Integer(n) }
  raise 'phase schema mismatch' unless phases.length==phase_headers.length && phases.all? { |n| n>=0 }
  resource=File.read(dir+'/build.stderr')
  wall=resource.scan(/^\s*([0-9.]+) real\s+[0-9.]+ user\s+[0-9.]+ sys$/).flatten
  rss=resource.scan(/^\s*([0-9]+)\s+maximum resident set size$/).flatten
  raise 'resource record mismatch' unless wall.length==1 && rss.length==1
  sections=File.read(dir+'/sections.txt')
  text=sections.scan(/^__text\s+(\d+)\s+/).flatten
  total=sections.scan(/^Total\s+(\d+)\s*$/).flatten
  raise 'section record mismatch' unless text.length==1 && total.length==1
  out << [r.fetch('fixture'),r.fetch('backend'),Integer(r.fetch('binary_bytes')),Integer(text[0]),Integer(total[0]),Float(wall[0]),Integer(rss[0])]+phases
 end
end
puts "#{rows.length} diagnostic workload rows checked; traced one-off builds are not a timing cohort; phase columns are not additive; total sections include zero-fill; RSS is not program RSS or heap"
