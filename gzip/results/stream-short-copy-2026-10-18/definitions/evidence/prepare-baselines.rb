require 'fileutils'
root=File.dirname(__FILE__)
source=File.read('/Users/orb/src/meh/bench/gzip/compare/meh/gunzip_stream.meh')
helpers=<<~MEH
  class StreamWork
  {
  	source:os.File
  	reader:gzip.GzipReader
  	count:int64
  	err:error
  	fn init(source:os.File) { self.source = source }
  }
  fn InitialiseWorker() {}
  fn DecodeStream(work:StreamWork)
  {
  	work.reader = gzip.NewReader(work.source)
  	n, e = io.Copy(new BenchDiscardWriter, work.reader)
  	work.count = n
  	work.err = e
  }

MEH
source=source.sub('fn main()',helpers+'fn main()')
before="\tstart = nano()\n\treader = gzip.NewReader(source)\n\tcount, e = io.Copy(new BenchDiscardWriter, reader)\n\telapsed = nano() - start\n\tif e == nil { e = reader.close() }"
after="\twork = new StreamWork(source)\n\tinitial = co InitialiseWorker()\n\twait(initial)\n\tstart = nano()\n\ttask = co DecodeStream(work)\n\twait(task)\n\telapsed = nano() - start\n\tcount = work.count\n\te = work.err\n\tif e == nil { e = work.reader.close() }"
abort 'timer marker missing' unless source.include?(before)
source=source.sub(before,after)
File.write(root+'/coroutine.meh',source)
FileUtils.cp('/tmp/meh-inflate-lookups-20261018/measure.rb',root+'/memory-measure.rb')
FileUtils.mkdir_p(root+'/coroutine')
FileUtils.cp('/tmp/meh-inflate-lookups-20261018/coroutine/main.meh',root+'/coroutine/main.meh')
script=File.read('/tmp/meh-inflate-lookups-20261018/compress-measure.rb')
File.write(root+'/compress-measure.rb',script)
runner=File.read(root+'/measure.rb')
runner=runner.sub("candidate=ENV.fetch('CANDIDATE','candidate')", "candidate=ENV.fetch('CANDIDATE','candidate')\nbaseline=ENV.fetch('BASELINE','baseline')\nenvironment['MEHPROCS']=ENV.fetch('WORKERS','1') if ENV['COROUTINE']=='1'")
runner=runner.gsub("['baseline',candidate]", "[baseline,candidate]")
runner=runner.sub("? candidate : 'baseline'", "? candidate : baseline")
runner=runner.sub('source_paths=[',"source_paths=[root+'/coroutine.meh',")
File.write(root+'/measure.rb',runner)
