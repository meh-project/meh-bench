require 'csv'
require 'digest'
require 'open3'
base = File.expand_path(__dir__)
roles = %w[byte word-byte word-rev]
cases = {
	'short7' => [7, -1, 0, 1_000_000],
	'word8-match' => [8, -1, 0, 1_000_000],
	'word8-first' => [8, 0, 0, 1_000_000],
	'word8-last' => [8, 7, 0, 1_000_000],
	'tail31' => [31, -1, 0, 1_000_000],
	'long-match' => [4096, -1, 0, 100_000],
	'long-first' => [4096, 0, 0, 1_000_000],
	'long-middle' => [4096, 2047, 0, 100_000],
	'long-last' => [4096, 4095, 0, 100_000],
	'long-tail' => [4099, -1, 0, 100_000],
	'unaligned-both' => [4096, -1, 1, 100_000],
	'unaligned-different' => [4096, -1, 2, 100_000]
}
identities = [base + '/llvm', base + '/main.meh', __FILE__]
before = identities.to_h { |path| [path, Digest::SHA256.file(path).hexdigest] }
File.write(base + '/inputs.sha256', before.map { |path, hash| hash + '  ' + path + "\n" }.join)
run = lambda do |role, args|
	started = Process.clock_gettime(Process::CLOCK_MONOTONIC)
	stdout, stderr, status = Open3.capture3(base + '/llvm', role, *args.map(&:to_s))
	elapsed = Process.clock_gettime(Process::CLOCK_MONOTONIC) - started
	expected = args[1] < 0 ? 0 : -args[3]
	raise "semantic failure #{role} #{args}: #{status} #{stdout} #{stderr}" unless status.success? && stderr.empty? && stdout == expected.to_s + "\n"
	elapsed
end
CSV.open(base + '/timings.tsv', 'w', col_sep: "\t") do |csv|
	csv << %w[scenario role sample length mismatch offset repeats wall_s]
	cases.each do |name, args|
		puts name
		roles.each { |role| run.call(role, args[0..2] + [10]) }
		(1..7).each do |sample|
			order = roles.rotate((sample - 1) % 3)
			order.reverse! if sample.even?
			order.each do |role|
				csv << [name, role, sample, *args, format('%.9f', run.call(role, args))]
				csv.flush
			end
		end
	end
end
raise 'input changed' unless before.all? { |path, hash| Digest::SHA256.file(path).hexdigest == hash }
File.write(base + '/DONE', "252 timed runs plus 36 warmups passed; input hashes unchanged.\n")
