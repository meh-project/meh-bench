root=File.dirname(__FILE__)
s=File.read(root+'/incremental-candidate.meh')
a=s.index("\tfn emitStored")
b=s.index("\tfn beginBlock",a)
p=s[a...b]
needle="\t\t\ti:int64 = 0\n"
body=needle+"\t\t\tfor i + 64 <= span\n\t\t\t{\n\t\t\t\treadBase = src + uint(sourceAt + done + i)\n\t\t\t\twriteBase = dst + uint(at + done + i)\n\t\t\t\twindowBase = windowItems + uint(self.windowPos + i)\n"
8.times do |i|
 body+="\t\t\t\tvalue#{i} = rawLoad64(readBase, #{i*8})\n\t\t\t\trawStore64(writeBase, #{i*8}, value#{i})\n\t\t\t\trawStore64(windowBase, #{i*8}, value#{i})\n"
end
body+="\t\t\t\ti += 64\n\t\t\t}\n"
abort 'missing stored marker' unless p.include?(needle)
p.sub!(needle,body)
s[a...b]=p
File.write(root+'/incremental-stored-candidate.meh',s)
