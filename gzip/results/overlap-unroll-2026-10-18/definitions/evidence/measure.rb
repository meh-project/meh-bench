require 'open3'
require 'digest'
root = '/tmp/meh-gzip-overlap-flush-20261018'
variants = ENV.fetch('VARIANTS', 'baseline overlap flush').split
abort 'invalid variants' unless variants.include?('baseline') && variants.uniq == variants && (variants - %w[baseline overlap flush]).empty?
environment = ENV.to_h.reject { |key, _| key.start_with?('MEH_', 'BENCH_') }
inputs = Dir['/tmp/meh-compression-audit/{mixed,text,source,random}.input'].sort +
	Dir['/tmp/meh-compression-corpora/inputs/**/*'].select { |f| File.file?(f) }.sort +
	Dir["#{root}/periodic-*.input"].sort
rounds = Integer(ENV.fetch('ROUNDS', '15'))
prefix = ENV.fetch('RESULT', 'pilot')
inputs = inputs.select { |path| path.match?(Regexp.new(ENV['INPUT_FILTER'])) } if ENV['INPUT_FILTER']
abort 'no inputs' if inputs.empty?
File.open("#{root}/#{prefix}-samples.tsv", 'w') do |raw|
	raw.puts "input\tround\tvariant\tns\trss_bytes\toutput_bytes"
	File.open("#{root}/#{prefix}-summary.tsv", 'w') do |summary|
		summary.puts "input\tvariant\tmedian_ns\tchange_pct\tp95_ns\tmedian_rss_bytes\tmax_rss_bytes"
		inputs.each do |input|
			samples = variants.to_h { |variant| [variant, []] }
			hashes = []
			(-2...rounds).each do |round|
				variants.rotate(round % variants.size).each do |variant|
					output = "#{root}/#{variant}.gz"
					actual = ENV.fetch('CONTROL', variant)
					abort 'invalid control' unless %w[baseline overlap flush].include?(actual)
					executable = "#{root}/#{actual}/compress"
					if ENV['EQUAL_PATHS'] == '1'
						label = { 'baseline' => 'a', 'overlap' => 'b', 'flush' => 'c' }.fetch(actual)
						executable = "#{root}/equal/#{label}/compress"
					end
					stdout, stderr, status = Open3.capture3(environment, executable, input, output, unsetenv_others: true)
					abort "#{input} #{variant}: #{stdout} #{stderr}" unless status.success? && stdout.match?(/\A\d+\n\z/) && stderr.match?(/\Abench_time_ns \d+\nbench_peak_rss_bytes \d+\n\z/)
					ns = stderr[/bench_time_ns (\d+)/, 1].to_i
					rss = stderr[/bench_peak_rss_bytes (\d+)/, 1].to_i
					abort 'invalid metrics' unless ns > 0 && rss > 0 && stdout.to_i == File.size(output)
					hashes << Digest::SHA256.file(output).hexdigest
					if round == -2
						decoded, err, decoded_status = Open3.capture3(environment, 'gzip', '-cd', output, unsetenv_others: true)
						abort "decode: #{err}" unless decoded_status.success? && err.empty? && decoded.b == File.binread(input)
					end
					if round >= 0
						samples[variant] << [ns, rss]
						raw.puts [input, round, variant, ns, rss, File.size(output)].join("\t")
						raw.flush
					end
				end
			end
			abort "outputs differ: #{input}" unless hashes.uniq.size == 1
			baseline = samples.fetch('baseline').map(&:first).sort[rounds / 2]
			samples.each do |variant, values|
				ns = values.map(&:first).sort
				rss = values.map(&:last).sort
				line = [input, variant, ns[rounds / 2], ((ns[rounds / 2].to_f / baseline - 1) * 100).round(2), ns[(rounds * 0.95).ceil - 1], rss[rounds / 2], rss[-1]].join("\t")
				summary.puts line; summary.flush
				puts line
			end
		end
	end
end
