root = File.dirname(__FILE__)
source = File.read(root + '/incremental-direct.meh')
first = source.index("\tfn emitStored(")
last = source.index("\tfn beginBlock()", first)
abort 'stored method missing' unless first && last
method = source[first...last]
kernel_start = method.index("\t\tdone:int64 = 0")
kernel_end = method.index("\t\tif self.windowCount < 32768", kernel_start)
abort 'stored loop missing' unless kernel_start && kernel_end
kernel = method[kernel_start...kernel_end].lines.map { |line| line.sub(/^\t/, '') }.join
kernel = kernel.gsub('self.windowPos', 'windowPos').gsub('windowItems', 'window')
kernel = kernel.gsub('sourceAt + done + i', 'done + i').gsub('at + done + i', 'done + i')
helper = "// Copy stored bytes into output and wrapped history without object arguments.\nfn gzipInflateStored(window:uint64, dst:uint64, src:uint64, windowPos:int64, amount:int64) int64\n{\n" + kernel + "\tret windowPos\n}\n\n"
wrapper = <<~'MEH'.lines.map { |line| "\t" + line }.join
fn emitStored(buf:[]byte, at:int64, source:[]byte, sourceAt:int64, amount:int64)
{
	dst = rawLoadPtr(rawAddr(buf), 24)
	dst = dst + uint(at)
	src = rawLoadPtr(rawAddr(source), 24)
	src = src + uint(sourceAt)
	windowItems = rawLoadPtr(rawAddr(self.window), 24)
	self.windowPos = gzipInflateStored(windowItems, dst, src, self.windowPos, amount)
	if self.windowCount < 32768
	{
		self.windowCount = self.windowCount + amount
		if self.windowCount > 32768 { self.windowCount = 32768 }
	}
	self.size = self.size + amount
}
MEH
source[first...last] = wrapper
source = source.sub('// GzipInflateState is the persistent state', helper + '// GzipInflateState is the persistent state')
old = [
 'self.windowPos = windowPos', 'self.windowCount = windowCount', 'self.size = size',
 'self.emitStored(buf, at + produced, self.br.data, self.br.pos, take)',
 'windowPos = self.windowPos', 'windowCount = self.windowCount', 'size = self.size'
].map { |line| "\t\t\t\t#{line}\n" }.join
replacement = <<~'MEH'.lines.map { |line| "\t\t\t\t" + line }.join
copySrc = rawLoadPtr(rawAddr(self.br.data), 24)
copySrc = copySrc + uint(self.br.pos)
copyDst = dstItems + uint(at + produced)
windowPos = gzipInflateStored(windowItems, copyDst, copySrc, windowPos, take)
if windowCount < 32768
{
	windowCount += take
	if windowCount > 32768 { windowCount = 32768 }
}
size += take
self.windowPos = windowPos
self.windowCount = windowCount
self.size = size
MEH
abort 'stored dispatch missing' unless source.scan(old).length == 1
source = source.sub(old, replacement)
File.write(root + '/incremental-final.meh', source)
File.write('/Users/orb/src/meh/stdlib/gzip/incremental.meh', source)
