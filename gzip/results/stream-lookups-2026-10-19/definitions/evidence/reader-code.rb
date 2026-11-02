root = File.dirname(__FILE__)
rows = []
%w[baseline production coroutine-baseline coroutine-final].each do |name|
	text = File.read(root + '/' + name + '.asm')
	body = text.split("<_mehfn.gzip.GzipInflateState_readInto>:\n", 2).last.split(/\n[0-9a-f]{16} <_mehfn\./, 2).first
	File.write(root + '/' + name + '-readInto.asm', body)
	calls = body.lines.map { |line| line[/\bbl\s+[^<]+<([^>]+)>/, 1] }.compact
	rows << [name, body.lines.count { |line| line.match?(/^[0-9a-f]+:/) }, calls.length, calls.count { |callee| callee.include?('listRetain') }, calls.count { |callee| callee.include?('listRelease') }, calls.count { |callee| callee.include?('listGet') }]
end
File.write(root + '/reader-code.tsv', "variant\tinstructions\tcall_sites\tlist_retains\tlist_releases\tlist_gets\n" + rows.map { |row| row.join("\t") + "\n" }.join)
puts File.read(root + '/reader-code.tsv')
