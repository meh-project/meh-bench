require 'open3'
require 'digest'
require 'csv'
root = File.dirname(__FILE__)
repo = '/Users/orb/src/meh'
rounds = Integer(ENV.fetch('ROUNDS', '75'))
row = CSV.read(root + '/inputs.tsv', headers: true, col_sep: "\t").find { |item| File.basename(item['input']) == 'random.input' }
abort 'no random input' unless row
implementations = %w[meh go zlib]
programs = {
	'compress' => {'meh' => root + '/compress-final', 'go' => root + '/references/compress-go', 'zlib' => root + '/references/compress-zlib'},
	'memory' => {'meh' => root + '/production-final', 'go' => root + '/references/decompress-go', 'zlib' => root + '/references/decompress-zlib'},
	'stream' => {'meh' => root + '/stream/production', 'go' => root + '/references/gunzip_stream-go', 'zlib' => root + '/references/gunzip_stream-zlib'}
}
environment = ENV.to_h.reject { |key, value| key.start_with?('MEH', 'BENCH_', 'GO') }
paths = Dir[repo + '/{mehc,stdlib}/**/*.meh'] + Dir[repo + '/bench/gzip/compare/{meh,cpp,go}/**/*'].select { |path| File.file?(path) } +
	programs.values.flat_map(&:values) + [row['input'], row['gzip'], root + '/inputs.tsv', File.expand_path(__FILE__), '/tmp/meh-buffer-freeze-20261018/fixpoint/second']
guards = paths.uniq.sort.to_h { |path| [path, Digest::SHA256.file(path).hexdigest] }
verify = -> { guards.each { |path, hash| abort 'changed ' + path unless Digest::SHA256.file(path).hexdigest == hash } }
verify.call
abort 'unexpected input' unless guards[row['input']] == row['sha256'] && guards[row['gzip']] == row['gzip_sha256']
File.write(root + '/random-comparison-sources.sha256', guards.map { |path, hash| hash + '  ' + path + "\n" }.join)
File.write(root + '/random-comparison-config.txt', "rounds=#{rounds}\nwarmups=2\ninput=#{row['input']}\nreference=#{row['gzip']}\nbytes=#{row['bytes']}\nGo=default gzip\nzlib=level 6\n")
zlib_version = nil
File.open(root + '/random-comparison-samples.tsv', 'w') do |file|
	file.puts "operation\tround\timplementation\tns\trss_bytes\toutput_bytes"
	programs.each do |operation, executables|
		hashes = {}
		(-2...rounds).each do |round|
			implementations.rotate(round % 3).each do |implementation|
				output = root + '/comparison-' + operation + '-' + implementation + '.out'
				arguments = [operation == 'compress' ? row['input'] : row['gzip']]
				arguments << output unless operation == 'stream'
				out, err, status = Open3.capture3(environment, executables.fetch(implementation), *arguments, unsetenv_others: true)
				metrics = err.match(/\Abench_time_ns (\d+)\nbench_peak_rss_bytes (\d+)\n(?:bench_zlib_version ([^\n]+)\n)?\z/)
				abort "#{operation} #{implementation}: #{out} #{err}" unless status.success? && out.match?(/\A\d+\n\z/) && metrics && metrics[1].to_i > 0 && metrics[2].to_i > 0
				if operation == 'compress' && implementation == 'zlib'
					abort 'missing zlib version' unless metrics[3]
					zlib_version ||= metrics[3]
					abort 'zlib version changed' unless metrics[3] == zlib_version
				else
					abort 'unexpected version metric' if metrics[3]
				end
				if operation == 'stream'
					abort 'wrong stream size' unless out.to_i == row['bytes'].to_i
				else
					abort 'wrong written size' unless out.to_i == File.size(output)
					hash = Digest::SHA256.file(output).hexdigest
					if operation == 'memory'
						abort 'wrong decoded bytes' unless hash == row['sha256']
					else
						hashes[implementation] ||= hash
						abort 'unstable compressed bytes' unless hashes[implementation] == hash
						if round == -2
							decoded, error, decoded_status = Open3.capture3(environment, 'gzip', '-cd', output, unsetenv_others: true)
							abort 'external decode failed: ' + error unless decoded_status.success? && error.empty? && Digest::SHA256.hexdigest(decoded) == row['sha256']
						end
					end
				end
				file.puts [operation, round, implementation, metrics[1], metrics[2], out.to_i].join("\t") if round >= 0
				file.flush
			end
		end
		File.write(root + '/random-compression-output-identities.tsv', "implementation\tsha256\n" + hashes.map { |name, hash| name + "\t" + hash + "\n" }.join) if operation == 'compress'
		puts operation + ': every output passed'
		STDOUT.flush
	end
end
verify.call
File.write(root + '/reference-zlib-version.txt', zlib_version + "\n")
puts 'source, input, executable and compiler guards passed'
