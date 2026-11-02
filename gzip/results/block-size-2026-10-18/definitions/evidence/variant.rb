root = '/tmp/meh-gzip-ratio-blocks-20261018'
sizes = { 'baseline' => 65535, 'k256' => 262140, 'm1' => 1048560, 'm8' => 8388480 }
size = sizes.fetch(ARGV.fetch(0))
{ 'deflate-baseline.meh' => 'deflate/deflate.meh', 'compress-baseline.meh' => 'gzip/compress.meh', 'stream-baseline.meh' => 'gzip/stream.meh' }.each do |baseline, target|
	source = File.read("#{root}/#{baseline}")
	abort "missing block size #{target}" unless source.scan('blockSize = 65535').size == 1
	File.write("#{root}/stdlib/#{target}", source.sub('blockSize = 65535', "blockSize = #{size}"))
end
