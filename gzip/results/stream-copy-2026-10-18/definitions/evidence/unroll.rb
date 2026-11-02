root=File.dirname(__FILE__)
s=File.read('stdlib/gzip/incremental.meh')
first=s.index("\tfn emitMatch"); last=s.index("\tfn emitStored",first)
p=s[first...last]
p.sub!("\t\tdone:int64 = 0", "\t\twindowPos = self.windowPos\n\t\tdone:int64 = 0")
p.gsub!('self.windowPos','windowPos')
p.sub!('windowPos = windowPos','windowPos = self.windowPos')
p.sub!("\t\tsourcePos = (windowPos - distance + 32768) & 32767\n\t\twindowPos = self.windowPos", "\t\twindowPos = self.windowPos\n\t\tsourcePos = (windowPos - distance + 32768) & 32767")
a=p.index("\t\t\t\tfor i = 0; i < 64; i += 8")
b=p.index("\t\t\t\tdone += 64",a)
body="\t\t\t\treadBase = windowItems + uint(sourcePos)\n\t\t\t\twriteBase = dst + uint(at + done)\n\t\t\t\twindowBase = windowItems + uint(windowPos)\n"
8.times do |i|
 body+="\t\t\t\tvalue#{i} = rawLoad64(readBase, #{i*8})\n\t\t\t\trawStore64(writeBase, #{i*8}, value#{i})\n\t\t\t\trawStore64(windowBase, #{i*8}, value#{i})\n"
end
p[a...b]=body
p.sub!("\t\tif self.windowCount < 32768", "\t\tself.windowPos = windowPos\n\t\tif self.windowCount < 32768")
s[first...last]=p
File.write(root+'/incremental-candidate.meh',s)
File.write(root+'/stdlib/gzip/incremental.meh',s)
