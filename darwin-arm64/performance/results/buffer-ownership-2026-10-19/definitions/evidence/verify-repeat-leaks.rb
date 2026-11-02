require 'open3'
require 'digest'
root = File.dirname(__FILE__)
environment = ENV.to_h.reject { |key, value| key.start_with?('MEH', 'BENCH_', 'GO') }
environment['MEH_LEAK'] = '1'
environment['MEHPROCS'] = '1'
%w[repeat repeat-co].each do |fixture|
	Dir[root + '/repeat-inputs/*.input'].sort.each do |input|
		out, err, status = Open3.capture3(environment, root + '/' + fixture + '-candidate', input, root + '/repeat-leak.gz', unsetenv_others: true)
		name = fixture + '-' + File.basename(input, '.input')
		File.write(root + '/' + name + '-leak.stdout', out)
		File.write(root + '/' + name + '-leak.stderr', err)
		abort name + ': ' + out + err unless status.success? && err.match?(/\Abench_time_ns \d+\nbench_peak_rss_bytes \d+\nmeh leak report: 0 object\(s\) never freed \(0 bytes total\)\n\z/)
		puts name + ': every compressed byte checked, zero leaks'
	end
end
repo = '/Users/orb/src/meh'
paths = Dir[repo + '/stdlib/**/*.meh'].sort
File.open(root + '/stdlib-equivalence.sha256', 'w') do |file|
	paths.each do |path|
		relative = path.delete_prefix(repo + '/stdlib/')
		baseline = root + '/baseline-stdlib/' + relative
		abort 'library snapshot differs: ' + relative unless File.binread(path) == File.binread(baseline)
		file.puts Digest::SHA256.file(path).hexdigest + '  ' + relative
	end
end
puts 'application stdlib snapshot equals guarded checkout sources'
