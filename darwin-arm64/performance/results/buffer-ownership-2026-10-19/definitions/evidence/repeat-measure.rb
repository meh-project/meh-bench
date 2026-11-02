require 'open3'
require 'digest'
root = File.dirname(__FILE__)
rounds = Integer(ENV.fetch('ROUNDS', '15'))
prefix = ENV.fetch('RESULT', 'repeat-pilot')
fixture = ENV['COROUTINE'] == '1' ? 'repeat-co' : 'repeat'
inputs = Dir[root + '/repeat-inputs/*.input'].sort
environment = ENV.to_h.reject { |key, value| key.start_with?('MEH', 'BENCH_', 'GO') }
environment['MEHPROCS'] = '1' if fixture == 'repeat-co'
paths = Dir['/Users/orb/src/meh/{mehc,stdlib}/**/*.meh'] + inputs +
	[root + '/' + fixture + '.meh', root + '/fixpoint/second', '/tmp/meh-auto-inline-20261018/hygienic/fixpoint/third', File.expand_path(__FILE__)] +
	%w[baseline candidate].map { |name| root + '/' + fixture + '-' + name }
guards = paths.to_h { |path| [path, Digest::SHA256.file(path).hexdigest] }
verify = -> { guards.each { |path, hash| abort 'changed ' + path unless Digest::SHA256.file(path).hexdigest == hash } }
verify.call
File.write(root + '/' + prefix + '-sources.sha256', guards.map { |path, hash| hash + '  ' + path + "\n" }.join)
File.write(root + '/' + prefix + '-config.txt', "rounds=#{rounds}\ninputs=#{inputs.length}\nfixture=#{fixture}\niterations=256\ninput_bytes=65536\n")
File.open(root + '/' + prefix + '-samples.tsv', 'w') do |file|
	file.puts "input\tround\tvariant\tns\trss_bytes"
	inputs.each do |input|
		expected_hash = nil
		expected_total = nil
		(-2...rounds).each do |round|
			%w[baseline candidate control].rotate(round % 3).each do |variant|
				app = root + '/' + fixture + '-' + (variant == 'candidate' ? 'candidate' : 'baseline')
				output = root + '/repeat-' + variant + '.gz'
				out, err, status = Open3.capture3(environment, app, input, output, unsetenv_others: true)
				metrics = err.match(/\Abench_time_ns (\d+)\nbench_peak_rss_bytes (\d+)\n\z/)
				abort "#{fixture} #{variant}: #{out} #{err}" unless status.success? && out.match?(/\A\d+\n\z/) && metrics
				hash = Digest::SHA256.file(output).hexdigest
				expected_hash ||= hash
				expected_total ||= out.to_i
				abort 'output differs' unless hash == expected_hash && out.to_i == expected_total && expected_total == 256 * File.size(output)
				file.puts [input, round, variant, metrics[1], metrics[2]].join("\t") if round >= 0
				file.flush
			end
		end
		puts File.basename(input)
		STDOUT.flush
	end
end
verify.call
puts 'guards and every checked compression passed'
