require 'fileutils'
root = File.dirname(__FILE__)
FileUtils.mkdir_p(root + '/repeat-inputs')
%w[mixed random text].each do |name|
	File.binwrite(root + '/repeat-inputs/' + name + '.input', File.binread('/tmp/meh-compression-audit/' + name + '.input', 65536))
end
common = <<~'MEH'
@inc gzip
@inc os

class RepeatWork
{
	data:[]byte
	expected:[]byte
	total:int64
	fn init(data:[]byte, expected:[]byte) { self.data = data; self.expected = expected; self.total = 0 }
}
fn CompressOne(data:[]byte, expected:[]byte) int64
{
	out = gzip.Gzip(data)
	if len(out) != len(expected) { eprintln("repeat size mismatch"); exit(2) }
	for i = 0; i < len(out); i += 1
	{
		if out[i] != expected[i] { eprintln("repeat byte mismatch"); exit(3) }
	}
	ret len(out)
}
fn RepeatCompress(work:RepeatWork)
{
	total:int64 = 0
	for iteration = 0; iteration < 256; iteration += 1 { total += CompressOne(work.data, work.expected) }
	work.total = total
}
fn WarmWorker() {}
MEH
main = <<~'MEH'
fn main()
{
	args = argv
	if len(args) != 2 { exit(1) }
	data, e = os.ReadfileBytes(args[0])
	if e != nil { eprintln("read: {}", e); exit(1) }
	expected = gzip.Gzip(data)
	decoded, e = gzip.Gunzip(expected)
	if e != nil or len(decoded) != len(data) { exit(4) }
	for i = 0; i < len(data); i += 1 { if decoded[i] != data[i] { exit(5) } }
	work = new RepeatWork(data, expected)
	start = nano()
	RepeatCompress(work)
	elapsed = nano() - start
	if work.total != 256 * len(expected) { exit(6) }
	eprintln("bench_time_ns {}", elapsed)
	eprintln("bench_peak_rss_bytes {}", os.PeakRSS())
	e = os.Writefile(args[1], str(expected, 0, len(expected)))
	if e != nil { eprintln("write: {}", e); exit(7) }
	println(work.total)
}
MEH
File.write(root + '/repeat.meh', common + main)
co = main.sub("\tstart = nano()", "\twarm = co WarmWorker()\n\twait(warm)\n\tstart = nano()")
co = co.sub("\tRepeatCompress(work)", "\ttask = co RepeatCompress(work)\n\twait(task)")
File.write(root + '/repeat-co.meh', common + co)
