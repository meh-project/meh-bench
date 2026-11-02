require 'open3'
require 'digest'
root = '/tmp/meh-gzip-competition-20261018'
inputs = Dir['/tmp/meh-compression-audit/{mixed,text,source,random}.input'].sort +
	Dir['/tmp/meh-compression-corpora/inputs/**/*'].select { |path| File.file?(path) }.sort +
	Dir['/tmp/meh-gzip-overlap-flush-20261018/periodic-*.input'].sort
inputs = inputs.select { |path| path.match?(Regexp.new(ENV['INPUT_FILTER'])) } if ENV['INPUT_FILTER']
rounds = Integer(ENV.fetch('ROUNDS', '15'))
prefix = ENV.fetch('RESULT', 'comparison')
variants = %w[meh zlib go]
environment = ENV.to_h.reject { |key, _| key.start_with?('MEH', 'BENCH_', 'GO') }
versions = []
File.open("#{root}/#{prefix}-samples.tsv", 'w') do |raw|
	raw.puts "input\tround\tvariant\tns\trss_bytes\toutput_bytes"
	File.open("#{root}/#{prefix}-summary.tsv", 'w') do |summary|
		summary.puts "input\tvariant\tmedian_ns\tp95_ns\tmedian_rss_bytes\tmax_rss_bytes\toutput_bytes"
		inputs.each do |input|
			samples = variants.to_h { |variant| [variant, []] }
			hashes = variants.to_h { |variant| [variant, []] }
			sizes = {}
			(-2...rounds).each do |round|
				variants.rotate(round % variants.size).each do |variant|
					output = "#{root}/#{variant}.gz"
					stdout, stderr, status = Open3.capture3(environment, "#{root}/#{variant}", input, output, unsetenv_others: true)
					pattern = /\Abench_time_ns (\d+)\nbench_peak_rss_bytes (\d+)\n\z/
					pattern = /\Abench_time_ns (\d+)\nbench_peak_rss_bytes (\d+)\nbench_zlib_version ([^\n]+)\n\z/ if variant == 'zlib'
					metrics = stderr.match(pattern)
					abort "#{input} #{variant}: #{stdout} #{stderr}" unless status.success? && stdout.match?(/\A\d+\n\z/) && metrics
					ns, rss = metrics[1].to_i, metrics[2].to_i
					versions << metrics[3] if variant == 'zlib'
					abort 'invalid metrics or size' unless ns > 0 && rss > 0 && stdout.to_i == File.size(output)
					hashes[variant] << Digest::SHA256.file(output).hexdigest
					sizes[variant] = File.size(output)
					if round == -2
						decoded, err, decoded_status = Open3.capture3(environment, 'gzip', '-cd', output, unsetenv_others: true)
						abort "decode: #{err}" unless decoded_status.success? && err.empty? && decoded.b == File.binread(input)
					end
					if round >= 0
						samples[variant] << [ns, rss]
						raw.puts [input, round, variant, ns, rss, sizes[variant]].join("\t")
						raw.flush
					end
				end
			end
			hashes.each { |variant, values| abort "unstable output: #{input} #{variant}" unless values.uniq.size == 1 }
			samples.each do |variant, values|
				ns, rss = values.map(&:first).sort, values.map(&:last).sort
				line = [input, variant, ns[rounds / 2], ns[(rounds * 0.95).ceil - 1], rss[rounds / 2], rss[-1], sizes[variant]].join("\t")
				summary.puts line; summary.flush
				puts line
			end
		end
	end
end
abort 'zlib version changed' unless versions.uniq.size == 1
File.write("#{root}/zlib-version.txt", versions.uniq.join("\n") + "\n")
