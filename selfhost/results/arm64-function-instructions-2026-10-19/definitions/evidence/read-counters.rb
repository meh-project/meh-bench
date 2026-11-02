fields=%w[raw_allocs raw_frees reuse_hits chunk_maps direct_maps direct_unmaps lock_acquires lock_retries retains releases destroys]
lines=File.readlines(ARGV.fetch(0)).select { |line| line.start_with?('meh memory stats:') }
raise 'exactly one allocator-event report required' unless lines.length==1
pattern='\\Ameh memory stats: '+fields.map { |field| field+'=([0-9]+)' }.join(' ')+'\\n?\\z'
match=Regexp.new(pattern).match(lines[0]) or raise 'malformed allocator-event report'
values=match.captures.map { |value| Integer(value) }
raise 'allocator hooks inactive' unless values[0]>0
puts fields.join("\t")
puts values.join("\t")
