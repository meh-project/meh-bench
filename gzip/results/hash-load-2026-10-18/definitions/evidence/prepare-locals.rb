root=File.dirname(__FILE__)
s=File.read("#{root}/tokens-baseline.meh")
s=s.sub('fn dfdeflateMatchHashShort(items:uint64, pos:int64) int64','fn dfdeflateMatchHashShort(value:int64) int64').sub('h = uint(rawLoad32(items, pos))','h = uint(value)')
s=s.sub('fn dfdeflateMatchHashLong(items:uint64, pos:int64) int64','fn dfdeflateMatchHashLong(value:int64) int64').sub('h = uint(rawLoad64(items, pos))','h = uint(value)')
s=s.gsub(/^(\s*)(short|long|endHash) = dfdeflateMatchHash(Short|Long)\(items, (pos(?: \+ best)?)\)$/) do
 indent,name,kind,pos=$1,$2,$3,$4
 width=kind=='Short' ? 32:64
 "#{indent}#{name} = rawLoad#{width}(items, #{pos})\n#{indent}#{name} = dfdeflateMatchHash#{kind}(#{name})"
end
range=s[/^fn dfdeflateMatchInsertRange\(.*?^\}/m]
r=range.sub("\t\tshort = rawLoad32(items, pos)\n\t\tshort = dfdeflateMatchHashShort(short)","\t\tword = rawLoad64(items, pos)\n\t\tshort = dfdeflateMatchHashShort(word)")
r=r.sub("\t\tlong = rawLoad64(items, pos)\n\t\tlong = dfdeflateMatchHashLong(long)","\t\tlong = dfdeflateMatchHashLong(word)")
abort 'range unchanged' if range==r
s=s.sub(range,r)
File.write("#{root}/tokens-locals.meh",s)
