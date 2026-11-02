root=File.dirname(__FILE__)
s=File.read(root+'/inflate-baseline.meh')
a=s.index("\t\ti = 0\n",s.index('fn dfdeflateInflateCodes('))
b=s.index("\toutlen = newLength",a)
abort 'copy block not found' unless a && b
body=s[a...b].lines.map { |l| l.start_with?("\t\t") ? l[1..-1] : l }.join
helper="// The caller validates distance, output limits and capacity before copying.\nfn dfdeflateInflateCopyMatch(outitems:uint64, start:int64, length:int64, distance:int64)\n{\n"+body+"}\n\n"
s[a...b]="\tdfdeflateInflateCopyMatch(outitems, start, length, distance)\n"
s.sub!('// dfdeflateInflateCodes runs',helper+'// dfdeflateInflateCodes runs')
File.write(root+'/inflate-copy.meh',s)
File.write(root+'/stdlib/deflate/inflate.meh',s)
