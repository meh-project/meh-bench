require 'open3'
require 'digest'
require 'csv'
root = File.dirname(__FILE__)
repo = '/Users/orb/src/meh'
fixture = ARGV.fetch(0)
abort 'unsupported fixture' unless %w[stream coroutine memory].include?(fixture)
rounds = Integer(ENV.fetch('ROUNDS', '75'))
prefix = ENV.fetch('RESULT', fixture + '-confirmed')
inputs = CSV.read(root + '/inputs.tsv', headers: true, col_sep: "\t")
inputs = inputs.select { |row| row['input'].match?(Regexp.new(ENV['INPUT_FILTER'])) } if ENV['INPUT_FILTER']
environment = ENV.to_h.reject { |key, value| key.start_with?('MEH', 'BENCH_', 'GO') }
environment['MEHPROCS'] = '1' if fixture == 'coroutine'
paths = Dir[repo + '/{mehc,stdlib}/**/*.meh'] + Dir[root + '/{baseline-stdlib,build-stdlib}/**/*.meh'] +
	inputs.flat_map { |row| [row['input'], row['gzip']] } +
	%w[baseline candidate].map { |variant| root + '/' + fixture + '/' + variant } +
	[root + '/inputs.tsv', root + '/coroutine.meh', File.expand_path(__FILE__), repo + '/bench/gzip/compare/meh/gunzip_stream.meh', repo + '/bench/gzip/compare/meh/decompress.meh', '/tmp/meh-auto-inline-20261018/hygienic/fixpoint/third', '/tmp/meh-buffer-freeze-20261018/fixpoint/second']
guards = paths.uniq.sort.to_h { |path| [path, Digest::SHA256.file(path).hexdigest] }
verify = -> { guards.each { |path, hash| abort 'changed ' + path unless Digest::SHA256.file(path).hexdigest == hash } }
verify.call
File.write(root + '/' + prefix + '-sources.sha256', guards.map { |path, hash| hash + '  ' + path + "\n" }.join)
File.write(root + '/' + prefix + '-config.txt', "fixture=#{fixture}\nrounds=#{rounds}\ninputs=#{inputs.length}\nwarmups=2\nbaseline=d8b4fecc\ncandidate=43671991\n")
File.open(root + '/' + prefix + '-samples.tsv', 'w') do |file|
	file.puts "input\tround\tvariant\tns\trss_bytes"
	inputs.each do |row|
		abort 'input identity differs' unless guards[row['input']] == row['sha256'] && guards[row['gzip']] == row['gzip_sha256']
		(-2...rounds).each do |round|
			%w[baseline candidate control].rotate(round % 3).each do |variant|
				app = root + '/' + fixture + '/' + (variant == 'candidate' ? 'candidate' : 'baseline')
				arguments = [row['gzip']]
				output = root + '/decoded-' + variant + '.out'
				arguments << output if fixture == 'memory'
				out, err, status = Open3.capture3(environment, app, *arguments, unsetenv_others: true)
				metrics = err.match(/\Abench_time_ns (\d+)\nbench_peak_rss_bytes (\d+)\n\z/)
				abort "#{fixture} #{variant}: #{out} #{err}" unless status.success? && metrics && out == row['bytes'] + "\n" && metrics[1].to_i > 0 && metrics[2].to_i > 0
				abort 'decoded bytes differ' if fixture == 'memory' && Digest::SHA256.file(output).hexdigest != row['sha256']
				file.puts [row['input'], round, variant, metrics[1], metrics[2]].join("\t") if round >= 0
				file.flush
			end
		end
		puts fixture + ': ' + row['input']
		STDOUT.flush
	end
end
verify.call
puts 'all result, source, input, compiler and program guards passed'
