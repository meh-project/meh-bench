root=File.dirname(__FILE__)
s=File.read(root+'/inflate-compact-copy.meh')
old="\t\t\tcopyDistance = ((8 + distance - 1) / distance) * distance"
abort 'period calculation missing' unless s.include?(old)
s.sub!(old,"\t\t\tcopyDistance = distance * 2\n\t\t\tif distance == 3 { copyDistance = 9 }")
File.write(root+'/inflate-leaf-copy.meh',s)
src=File.read('bench/gzip/compare/meh/decompress.meh')
work=<<'MEH'
class DecodeWork
{
	raw:[]byte
	out:[]byte
	err:error
	fn init(raw:[]byte) { self.raw = raw }
}
fn InitialiseWorker() {}
fn Decode(work:DecodeWork)
{
	out, e = gzip.Gunzip(work.raw)
	work.out = out
	work.err = e
}

MEH
src.sub!('fn main()',work+'fn main()')
src.sub!("\tstart = nano()\n\tout, ge = gzip.Gunzip(raw)", "\twork = new DecodeWork(raw)\n\tinitial = co InitialiseWorker()\n\twait(initial)\n\tstart = nano()\n\ttask = co Decode(work)\n\twait(task)\n\tout = work.out\n\tge = work.err")
File.write(root+'/coroutine/main.meh',src)
