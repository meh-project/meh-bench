require 'digest'
root = File.dirname(__FILE__)
def text_section(path)
	data = File.binread(path)
	abort 'not a 64-bit little-endian Mach-O' unless data.byteslice(0, 4).bytes == [207, 250, 237, 254]
	commands = data.byteslice(16, 4).unpack1('L<')
	cursor = 32
	commands.times do
		command, size = data.byteslice(cursor, 8).unpack('L<2')
		if command == 25
			sections = data.byteslice(cursor + 64, 4).unpack1('L<')
			sections.times do |index|
				section = cursor + 72 + index * 80
				name = data.byteslice(section, 16).split("\0").first
				segment = data.byteslice(section + 16, 16).split("\0").first
				next unless name == '__text' && segment == '__TEXT'
				length = data.byteslice(section + 40, 8).unpack1('Q<')
				offset = data.byteslice(section + 48, 4).unpack1('L<')
				return data.byteslice(offset, length)
			end
		end
		cursor += size
	end
	abort 'no instruction section'
end
variants = %w[fixpoint/first fixpoint/second fixpoint/third stream-baseline stream-candidate coroutine-baseline coroutine-candidate memory-baseline memory-candidate compress-baseline compress-final]
rows = variants.map do |name|
	path = root + '/' + name
	bytes = text_section(path)
	[name, File.size(path), Digest::SHA256.file(path).hexdigest, bytes.bytesize, Digest::SHA256.hexdigest(bytes)]
end
File.write(root + '/code-identities.tsv', "variant\tfile_bytes\tfile_sha256\ttext_bytes\ttext_sha256\n" + rows.map { |row| row.join("\t") + "\n" }.join)
%w[stream coroutine memory].each do |name|
	a = rows.find { |row| row[0] == name + '-baseline' }
	b = rows.find { |row| row[0] == name + '-candidate' }
	abort name + ' instruction section differs' unless a[3..4] == b[3..4]
	puts name + ': identical instruction sections'
end
a = rows.find { |row| row[0] == 'fixpoint/second' }
b = rows.find { |row| row[0] == 'fixpoint/third' }
abort 'second/third instructions differ' unless a[3..4] == b[3..4]
puts 'second/third compilers: identical instruction sections'
