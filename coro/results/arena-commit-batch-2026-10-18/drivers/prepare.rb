require 'fileutils'
require 'digest'
root='/Users/orb/src/meh'
out=File.dirname(__FILE__)
raise 'clone exists' if File.exist?(out+'/stdlib')
FileUtils.cp_r(root+'/stdlib',out+'/stdlib')
FileUtils.cp(root+'/stdlib/runtime/coro_arena.meh',out+'/original.meh')
path=out+'/stdlib/runtime/coro_arena.meh'
s=File.read(path)
old=s[/\t\t\tslot = coroArenaCursor\n.*?\n\t\t}\n\t\trawStorePtr\(slots/m]
raise 'missing take body' unless old
new=<<'MEH'
			// Commit exactly the pages needed by this refill in one request.
			// The arena lock owns the cursor and the unassigned suffix.
			fresh = int((coroArenaChunkEnd - coroArenaCursor) / stride)
			if fresh > capacity - count { fresh = capacity - count }
			slot = coroArenaCursor
			nextCursor = slot + uint(fresh) * stride
			page = meh_native_page_size()
			if page < 1 { page = 4096 }
			pageSize = uint(page)
			commitEnd = ((nextCursor + pageSize - 1) / pageSize) * pageSize
			if commitEnd > coroArenaCommitted
			{
				if coroMemCommit(coroArenaCommitted,
					commitEnd - coroArenaCommitted, 3) != 0
				{
					// A larger request may fail where a single slot succeeds.
					// Retain the original prefix-progress behaviour on failure.
					if fresh == 1 { break }
					fresh = 1
					nextCursor = slot + stride
					commitEnd = ((nextCursor + pageSize - 1) / pageSize) * pageSize
					if commitEnd > coroArenaCommitted and coroMemCommit(
						coroArenaCommitted, commitEnd - coroArenaCommitted, 3) != 0
					{
						break
					}
				}
				coroArenaCommitted = commitEnd
			}
			for i = 0; i < fresh; i += 1
			{
				rawStorePtr(slots, (count + i) * 8, slot + uint(i) * stride)
			}
			coroArenaCursor = nextCursor
			count += fresh
			continue
		}
		rawStorePtr(slots
MEH
s=s.sub(old,new.rstrip)
File.write(path,s)
File.open(out+'/original-stdlib.sha256','w') do |f|
 Dir.glob(root+'/stdlib/**/*.{meh,c,h,s,ll}').sort.each { |p| f.puts "#{Digest::SHA256.file(p).hexdigest}  #{p.delete_prefix(root+'/')}" }
end
puts path
