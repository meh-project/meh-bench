root = File.dirname(__FILE__)
source = File.read(root + '/incremental-leaf.meh')
# Match the existing four-tab block without relying on heredoc indentation.
old = [
 'self.windowPos = windowPos', 'self.windowCount = windowCount',
 'self.size = size', 'produced += self.emitMatch(buf, at + produced, take)',
 'windowPos = self.windowPos', 'windowCount = self.windowCount', 'size = self.size'
].map { |line| "\t\t\t\t#{line}\n" }.join
replacement = <<~'MEH'.lines.map { |line| "\t\t\t\t" + line }.join
distance = self.matchDistance
copyDst = dstItems + uint(at + produced)
if distance < 8 and take >= 32
{
	gzipInflateShortMatch(windowItems, copyDst, windowPos, take, distance)
	windowPos = (windowPos + take) & 32767
}
else { windowPos = gzipInflateMatch(windowItems, copyDst, windowPos, take, distance) }
if windowCount < 32768
{
	windowCount += take
	if windowCount > 32768 { windowCount = 32768 }
}
self.matchRemaining = self.matchRemaining - take
size += take
produced += take
self.windowPos = windowPos
self.windowCount = windowCount
self.size = size
MEH
abort 'match dispatch missing' unless source.scan(old).length == 1
source = source.sub(old, replacement)
File.write(root + '/incremental-direct.meh', source)
File.write('/Users/orb/src/meh/stdlib/gzip/incremental.meh', source)
