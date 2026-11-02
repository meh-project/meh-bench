require 'digest'
require 'open3'

def text_section(path)
	data = File.binread(path)
	abort 'not Mach-O' unless data.byteslice(0, 4).bytes == [207, 250, 237, 254]
	cursor = 32
	data.byteslice(16, 4).unpack1('L<').times do
		command, size = data.byteslice(cursor, 8).unpack('L<2')
		if command == 25
			data.byteslice(cursor + 64, 4).unpack1('L<').times do |index|
				section = cursor + 72 + index * 80
				if data.byteslice(section, 16).split("\0").first == '__text' && data.byteslice(section + 16, 16).split("\0").first == '__TEXT'
					length = data.byteslice(section + 40, 8).unpack1('Q<')
					offset = data.byteslice(section + 48, 4).unpack1('L<')
					return data.byteslice(offset, length)
				end
			end
		end
		cursor += size
	end
	abort 'no text section'
end

root = File.dirname(__FILE__)
rows = %w[memory stream coroutine compress].flat_map do |fixture|
	%w[baseline candidate].map do |variant|
		path = root + '/' + fixture + '/' + variant
		bytes = text_section(path)
		[fixture, variant, File.size(path), Digest::SHA256.file(path).hexdigest, bytes.bytesize, Digest::SHA256.hexdigest(bytes)]
	end
end
%w[baseline candidate].each do |variant|
	abort 'symbols changed instructions' unless text_section(root + '/stream/' + variant) == text_section(root + '/stream/' + variant + '-symbols')
end
File.write(root + '/code-identities.tsv', "fixture\tvariant\tfile_bytes\tfile_sha256\ttext_bytes\ttext_sha256\n" + rows.map { |row| row.join("\t") + "\n" }.join)
counts = []
%w[baseline candidate].each do |variant|
	path = root + '/stream/' + variant + '-symbols'
	symbols, status = Open3.capture2('/opt/homebrew/opt/llvm/bin/llvm-nm', '-n', '--defined-only', path)
	abort 'nm failed' unless status.success?
	rows = symbols.lines.map { |line| line.match(/^([0-9a-f]+) [tT] (.+)$/) }.compact.map { |m| [m[1].to_i(16), m[2]] }.reject { |address, name| name.start_with?('.L', 'ltmp') }
	%w[gzipInflateStored gzipInflateMatch gzipInflateShortMatch huffmanDecodeFast inflateBitsFast].each do |name|
		found = rows.find { |address, symbol| symbol == '_mehfn.gzip.' + name }
		next unless found
		start = found[0]
		finish = rows.map(&:first).select { |address| address > start }.min
		text, status = Open3.capture2('/opt/homebrew/opt/llvm/bin/llvm-objdump', '--disassemble', '--no-show-raw-insn', '--start-address=' + start.to_s, '--stop-address=' + finish.to_s, path)
		abort 'objdump failed' unless status.success?
		File.write(root + '/' + variant + '-' + name + '.asm', text)
		count = text.lines.count { |line| line.match?(/^\s*[0-9a-f]+:\s+\w/) }
		counts << [variant, name, finish - start, count]
	end
end
File.write(root + '/kernel-code.tsv', "variant\tfunction\tbytes\tinstructions\n" + counts.map { |row| row.join("\t") + "\n" }.join)
puts counts.map { |row| row.join("\t") }
puts 'Stripped/symbol instruction sections match for both streaming applications.'
