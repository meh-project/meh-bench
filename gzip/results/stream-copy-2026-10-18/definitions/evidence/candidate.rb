root='/tmp/meh-decode-refresh-20261018'
s=File.read('stdlib/gzip/incremental.meh')
first=s.index("\t\tdone:int64 = 0",s.index("\tfn emitMatch"))
last=s.index("\t\tif self.windowCount < 32768",first)
s[first...last]=<<'MEH'
		windowPos = self.windowPos
		done:int64 = 0
		for done < amount
		{
			span = amount - done
			toSourceWrap = 32768 - sourcePos
			toWindowWrap = 32768 - windowPos
			if span > toSourceWrap { span = toSourceWrap }
			if span > toWindowWrap { span = toWindowWrap }
			src = windowItems + uint(sourcePos)
			out = dst + uint(at + done)
			windowDst = windowItems + uint(windowPos)
			i:int64 = 0
			if distance >= 8
			{
				for i + 8 <= span
				{
					value = rawLoad64(src, i)
					rawStore64(out, i, value)
					rawStore64(windowDst, i, value)
					i += 8
				}
			}
			for i < span
			{
				value = rawLoad8(src, i)
				rawStore8(out, i, value)
				rawStore8(windowDst, i, value)
				i += 1
			}
			done += span
			sourcePos = (sourcePos + span) & 32767
			windowPos = (windowPos + span) & 32767
		}
		self.windowPos = windowPos
MEH
# Use local base addresses in the stored copy too.
first=s.index("\tfn emitStored")
last=s.index("\tfn beginBlock", first)
part=s[first...last]
part.sub!("\t\t\ti:int64 = 0", "\t\t\treadBase = src + uint(sourceAt + done)\n\t\t\twriteBase = dst + uint(at + done)\n\t\t\twindowBase = windowItems + uint(self.windowPos)\n\t\t\ti:int64 = 0")
part.gsub!('rawLoad64(src, sourceAt + done + i)', 'rawLoad64(readBase, i)')
part.gsub!('rawLoad8(src, sourceAt + done + i)', 'rawLoad8(readBase, i)')
part.gsub!('rawStore64(dst, at + done + i, value)', 'rawStore64(writeBase, i, value)')
part.gsub!('rawStore8(dst, at + done + i, value)', 'rawStore8(writeBase, i, value)')
part.gsub!('rawStore64(windowItems, self.windowPos + i, value)', 'rawStore64(windowBase, i, value)')
part.gsub!('rawStore8(windowItems, self.windowPos + i, value)', 'rawStore8(windowBase, i, value)')
s[first...last]=part
File.write(root+'/incremental-candidate.meh',s)
