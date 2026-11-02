root=File.dirname(__FILE__)
s=File.read(root+'/inflate-baseline.meh')
a=s.index("\t\ti = 0\n",s.index('fn dfdeflateInflateCodes('));b=s.index("\toutlen = newLength",a)
abort 'copy block missing' unless a && b
s[a...b]="\t\tdfdeflateInflateCopyMatch(outitems, start, length, distance)\n"
helper=<<'MEH'
// The caller validates distance, output limits and capacity before copying.
fn dfdeflateInflateCopyMatch(outitems:uint64, start:int64, length:int64, distance:int64)
{
	dst = outitems + uint(start)
	i:int64 = 0
	if distance == 1 or distance == 2 or distance == 4
	{
		pattern:int64 = 0
		if distance == 1
		{
			pattern = rawLoad8(outitems, start - 1)
			pattern = pattern | (pattern << 8)
			pattern = pattern | (pattern << 16)
		}
		else if distance == 2
		{
			pattern = rawLoad16(outitems, start - 2)
			pattern = pattern | (pattern << 16)
		}
		else { pattern = rawLoad32(outitems, start - 4) }
		pattern = pattern | (pattern << 32)
		for i + 8 <= length
		{
			rawStore64(dst, i, pattern)
			i += 8
		}
	}
	else
	{
		copyDistance = distance
		if distance < 8
		{
			// Seed a whole multiple of the period, then every word load
			// comes entirely from bytes already produced by this match.
			copyDistance = ((8 + distance - 1) / distance) * distance
			for i < copyDistance and i < length
			{
				rawStore8(dst, i, rawLoad8(outitems, start + i - distance))
				i += 1
			}
		}
		src = outitems + uint(start - copyDistance)
		for i + 8 <= length
		{
			rawStore64(dst, i, rawLoad64(src, i))
			i += 8
		}
	}
	for i < length
	{
		rawStore8(dst, i, rawLoad8(outitems, start + i - distance))
		i += 1
	}
}

MEH
# A short original distance can exceed start only after rounding; avoid
# constructing an address below the allocation when there are no words left.
helper.sub!("\t\tsrc = outitems + uint(start - copyDistance)\n\t\tfor i + 8 <= length", "\t\tsrc = dst + uint(i - copyDistance)\n\t\tdstWord = dst + uint(i)\n\t\tremaining = length - i\n\t\tword:int64 = 0\n\t\tfor word + 8 <= remaining")
helper.sub!("\t\t\trawStore64(dst, i, rawLoad64(src, i))\n\t\t\ti += 8", "\t\t\trawStore64(dstWord, word, rawLoad64(src, word))\n\t\t\tword += 8")
helper.sub!("\t\t}\n\t}\n\tfor i < length", "\t\t}\n\t\ti += word\n\t}\n\tfor i < length")
s.sub!('// dfdeflateInflateCodes runs',helper+'// dfdeflateInflateCodes runs')
File.write(root+'/inflate-word-copy.meh',s)
File.write(root+'/stdlib/deflate/inflate.meh',s)
