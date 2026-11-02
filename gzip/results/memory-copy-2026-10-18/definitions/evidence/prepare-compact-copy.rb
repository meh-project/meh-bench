root=File.dirname(__FILE__)
s=File.read(root+'/inflate-word-copy.meh')
a=s.index("\t\tsrc = dst + uint(i - copyDistance)")
b=s.index("\t\ti += word\n",a)
abort 'word body missing' unless a && b
s[a...b+"\t\ti += word\n".length]=<<'MEH'
		src = dst - uint(copyDistance)
		for i + 8 <= length
		{
			rawStore64(dst, i, rawLoad64(src, i))
			i += 8
		}
MEH
File.write(root+'/inflate-compact-copy.meh',s)
File.write(root+'/stdlib/deflate/inflate.meh',s)
