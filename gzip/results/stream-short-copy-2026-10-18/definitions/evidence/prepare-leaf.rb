root=File.dirname(__FILE__)
baseline=File.read(root+'/incremental-baseline.meh')
first=baseline.index("\t\tsourcePos = (windowPos - distance + 32768) & 32767")
last=baseline.index("\t\tself.windowPos = windowPos",first)
abort 'copy block missing' unless first && last
body=baseline[first...last].gsub('windowItems','window').gsub('at + done','done')
body=body.lines.map { |l| l.sub(/^\t\t/,"\t") }.join
helper="// Copy into output and history using only numeric values, so the loops\n// can use native local registers in coroutine programmes as well.\n"
helper+="fn gzipInflateMatch(window:uint64, dst:uint64, windowPos:int64, amount:int64, distance:int64) int64\n{\n"+body+"\tret windowPos\n}\n\n"
source=baseline.sub('// GzipInflateState is the persistent state',File.read(root+'/short-helper.meh')+helper+'// GzipInflateState is the persistent state')
first=source.index("\t\twindowItems = rawLoadPtr(rawAddr(self.window), 24)")
last=source.index("\t\tself.windowPos = windowPos",first)
abort 'emitter block missing' unless first && last
replacement=<<~MEH.lines.map { |l| "\t\t"+l }.join
  windowItems = rawLoadPtr(rawAddr(self.window), 24)
  dst = rawLoadPtr(rawAddr(buf), 24) + uint(at)
  distance = self.matchDistance
  windowPos = self.windowPos
  if distance < 8 and amount >= 32
  {
  	gzipInflateShortMatch(windowItems, dst, windowPos, amount, distance)
  	windowPos = (windowPos + amount) & 32767
  }
  else { windowPos = gzipInflateMatch(windowItems, dst, windowPos, amount, distance) }
MEH
source[first...last]=replacement
File.write(root+'/incremental-leaf.meh',source)
File.write('/Users/orb/src/meh/stdlib/gzip/incremental.meh',source)
