require 'fileutils'
root='/tmp/meh-gzip-insert-words-20261018'
repo='/Users/orb/src/meh'
FileUtils.cp_r("#{repo}/stdlib","#{root}/stdlib")
s=File.read("#{repo}/stdlib/deflate/tokens.meh")
File.write("#{root}/tokens-baseline.meh",s)
range=s[/^fn dfdeflateMatchInsertRange\(.*?^\}/m]
abort 'missing range' unless range
%w[shared packed combined].each do |variant|
 r=range.dup
 if %w[shared combined].include?(variant)
  r=r.sub("\t\tshort = dfdeflateMatchHashShort(items, pos)","\t\tword = uint(rawLoad64(items, pos))\n\t\tshort = int(((word * uint(2654435761)) & uint(0xFFFFFFFF)) >> 17)")
  r=r.sub('long = dfdeflateMatchHashLong(items, pos)','long = int(((word << 8) * uint(58295818150454627)) >> 49)')
 end
 if %w[packed combined].include?(variant)
  old="\t\trawStore32(prevItems, long * 8 + 4, rawLoad32(prevItems, long * 8))\n\t\trawStore32(prevItems, long * 8, pos)"
  new="\t\tprevious = uint(rawLoad32(prevItems, long * 8))\n\t\trawStore64(prevItems, long * 8, (previous << 32) | (uint(pos) & uint(0xFFFFFFFF)))"
  abort 'missing stores' unless r.include?(old)
  r=r.sub(old,new)
 end
 File.write("#{root}/tokens-#{variant}.meh",s.sub(range,r))
end
