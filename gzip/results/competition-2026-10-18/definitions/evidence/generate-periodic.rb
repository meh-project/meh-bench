require 'digest'
root = '/tmp/meh-gzip-overlap-flush-20261018'
%w[A ABC ABCDE ABCDEFG].each do |pattern|
	path = "#{root}/periodic-#{pattern.size}.input"
	File.binwrite(path, (pattern * ((8000000 + pattern.size - 1) / pattern.size)).byteslice(0, 8000000))
	puts "#{Digest::SHA256.file(path).hexdigest}  #{File.basename(path)}"
end
