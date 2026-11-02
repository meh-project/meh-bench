require 'open3'
require 'digest'
root = File.dirname(__FILE__)
rows = []
[['baseline', 'production-final'], ['compress-baseline', 'compress-final']].each do |before, after|
	contents = [before, after].map do |name|
		out, err, status = Open3.capture3('/opt/homebrew/opt/llvm/bin/llvm-objdump', '-s', root + '/' + name)
		abort err unless status.success?
		out.lines.reject { |line| line.include?('file format') || line.strip.empty? }.join
	end
	abort "section contents differ: #{before}" unless contents[0] == contents[1]
	rows << [before, after, Digest::SHA256.hexdigest(contents[0]), contents[0].bytesize]
end
File.write(root + '/unchanged-sections.tsv', "baseline\tcandidate\tdump_sha256\tdump_bytes\n" + rows.map { |row| row.join("\t") + "\n" }.join)
puts 'memory decode and compression section contents and addresses are identical'
