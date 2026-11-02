require 'open3'
require 'digest'
require 'csv'
root = File.dirname(__FILE__)
repo = '/Users/orb/src/meh'
fixture = ARGV.fetch(0)
abort 'unsupported fixture' unless %w[stream coroutine memory compress].include?(fixture)
rounds = Integer(ENV.fetch('ROUNDS', '75'))
prefix = ENV.fetch('RESULT', fixture + '-confirmed')
inputs = CSV.read(root + '/inputs.tsv', headers: true, col_sep: "\t")
inputs = inputs.select { |row| row['input'].match?(Regexp.new(ENV['INPUT_FILTER'])) } if ENV['INPUT_FILTER']
abort 'no matching inputs' if inputs.empty?
abort 'rounds must be positive' unless rounds > 0
environment = ENV.to_h.reject { |key, _| key.start_with?('MEH', 'BENCH_', 'GO') }
environment['MEHPROCS'] = '1' if fixture == 'coroutine'
paths = Dir[repo + '/{mehc,stdlib}/**/*'].select { |path| File.file?(path) } +
	Dir[root + '/stdlib/**/*'].select { |path| File.file?(path) } + inputs.flat_map { |row| [row['input'], row['gzip']] } +
	%w[baseline candidate].map { |variant| root + '/' + fixture + '/' + variant } +
	[root + '/inputs.tsv', root + '/coroutine.meh', File.expand_path(__FILE__),
	 repo + '/bench/gzip/compare/meh/gunzip_stream.meh', repo + '/bench/gzip/compare/meh/decompress.meh', repo + '/bench/gzip/compare/meh/compress.meh',
	 '/tmp/meh-buffer-freeze-20261018/fixpoint/second', root + '/fixpoint/second']
build_manifest = root + '/build-sources.sha256'
program_manifest = root + '/program-identities.tsv'
saved_build = File.readlines(build_manifest, chomp: true).to_h do |line|
	hash, path = line.split('  ', 2)
	abort 'invalid build manifest' unless hash&.match?(/\A[0-9a-f]{64}\z/) && path
	[path, hash]
end
saved_programs = CSV.read(program_manifest, headers: true, col_sep: "\t").to_h do |row|
	[row['program'], row['sha256']]
end
%w[baseline candidate].each do |variant|
	path = root + '/' + fixture + '/' + variant
	abort 'program absent from saved build identities: ' + path unless saved_programs.key?(path)
end
saved_identities = saved_build.merge(saved_programs)
saved_identities.each do |path, hash|
	abort 'differs from saved build identity: ' + path unless File.file?(path) && Digest::SHA256.file(path).hexdigest == hash
end
paths += saved_identities.keys + [build_manifest, program_manifest]
guards = paths.uniq.sort.to_h { |path| [path, Digest::SHA256.file(path).hexdigest] }
saved_identities.each { |path, hash| abort 'identity changed during preflight: ' + path unless guards[path] == hash }
verify = -> { guards.each { |path, hash| abort 'changed ' + path unless Digest::SHA256.file(path).hexdigest == hash } }
verify.call
File.write(root + '/' + prefix + '-sources.sha256', guards.map { |path, hash| hash + '  ' + path + "\n" }.join)
File.write(root + '/' + prefix + '-config.txt', "fixture=#{fixture}\nrounds=#{rounds}\ninputs=#{inputs.length}\nwarmups=2\nbaseline_compiler_source=a0\nlibrary_code=43671991\nevidence_docs=55ff6774,4308ba98\ncandidate=constant-raw-offset\n")
File.open(root + '/' + prefix + '-samples.tsv', 'w') do |file|
	file.puts "input\tround\tvariant\tns\trss_bytes"
	inputs.each do |row|
		abort 'input identity differs' unless guards[row['input']] == row['sha256'] && guards[row['gzip']] == row['gzip_sha256']
		encoded_hash = nil
		(-2...rounds).each do |round|
			%w[baseline candidate control].rotate(round % 3).each do |variant|
				app = root + '/' + fixture + '/' + (variant == 'candidate' ? 'candidate' : 'baseline')
				arguments = [fixture == 'compress' ? row['input'] : row['gzip']]
				output = root + '/output-' + variant + (fixture == 'compress' ? '.gz' : '.out')
				arguments << output if fixture == 'memory' || fixture == 'compress'
				out, err, status = Open3.capture3(environment, app, *arguments, unsetenv_others: true)
				metrics = err.match(/\Abench_time_ns (\d+)\nbench_peak_rss_bytes (\d+)\n\z/)
				expected = fixture == 'compress' && File.file?(output) ? File.size(output).to_s : row['bytes']
				abort "#{fixture} #{variant}: #{out} #{err}" unless status.success? && metrics && out == expected + "\n" && metrics[1].to_i > 0 && metrics[2].to_i > 0
				abort 'decoded bytes differ' if fixture == 'memory' && Digest::SHA256.file(output).hexdigest != row['sha256']
				if fixture == 'compress'
					hash = Digest::SHA256.file(output).hexdigest
					encoded_hash ||= hash
					abort 'encoded bytes differ' unless hash == encoded_hash
					if round == -2
						decoded, error, result = Open3.capture3('/usr/bin/gzip', '-cd', output)
						abort 'reference decoding differs' unless result.success? && error.empty? && Digest::SHA256.hexdigest(decoded) == row['sha256']
					end
				end
				file.puts [row['input'], round, variant, metrics[1], metrics[2]].join("\t") if round >= 0
				file.flush
			end
		end
		puts fixture + ': ' + row['input']
		STDOUT.flush
	end
end
verify.call
puts 'all result, source, input, compiler, program and byte guards passed'
