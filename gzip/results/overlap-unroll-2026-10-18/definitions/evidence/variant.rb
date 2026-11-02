root = '/tmp/meh-gzip-overlap-flush-20261018'
variant = ARGV.fetch(0)
abort variant unless %w[baseline overlap flush].include?(variant)
%w[gzip deflate].each do |mod|
	source = File.read("#{root}/#{mod}-match-baseline.meh")
	if variant == 'overlap'
		abort 'missing unroll gate' unless source.scan('if dist >= 8 and limit >= 64').size == 1
		source = source.sub('if dist >= 8 and limit >= 64', 'if limit >= 64')
	elsif variant == 'flush'
		needle = "\t\tfor nbits >= 8\n"
		abort 'missing token flush' unless source.scan(needle).size == 1
		chunk = "\t\tif nbits >= 32\n\t\t{\n\t\t\trawStore32(items, length, acc)\n\t\t\tlength += 4\n\t\t\tacc = acc >> 32\n\t\t\tnbits -= 32\n\t\t}\n"
		source = source.sub(needle, chunk + needle)
	end
	File.write("#{root}/stdlib/#{mod}/match.meh", source)
end
