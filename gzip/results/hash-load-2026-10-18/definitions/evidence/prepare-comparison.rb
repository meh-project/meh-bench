require 'digest'
r=File.dirname(__FILE__)
s=File.read('/tmp/meh-gzip-neon-batch-20261018/comparison/measure.rb')
s=s.sub("root = '/tmp/meh-gzip-neon-batch-20261018/comparison'", "root = '#{r}/comparison'")
s=s.sub('"#{root}/../sources.sha256"','"#{root}/sources.sha256"')
File.write("#{r}/comparison/measure.rb",s)
files=Dir.glob('/Users/orb/src/meh/{mehc,stdlib}/**/*').select { |p| File.file?(p) && p.match?(/\.(meh|c|h|s|ll)$/) }
files+=Dir.glob('/tmp/meh-compression-audit/{mixed,text,source,random}.input')
files+=Dir.glob('/tmp/meh-compression-corpora/inputs/**/*').select { |p| File.file?(p) }
files+=Dir.glob('/tmp/meh-gzip-overlap-flush-20261018/periodic-*.input')
files+=Dir.glob('/Users/orb/src/meh/bench/gzip/compare/**/*').select { |p| File.file?(p) }
files+=['/tmp/meh-auto-inline-20261018/hygienic/fixpoint/third']
File.write("#{r}/comparison/sources.sha256",files.sort.map { |p| "#{Digest::SHA256.file(p).hexdigest}  #{p}\n" }.join)
files=%w[meh go zlib].map { |v| "#{r}/comparison/#{v}" }
File.write("#{r}/comparison/reference.sha256",files.sort.map { |p| "#{Digest::SHA256.file(p).hexdigest}  #{p}\n" }.join)
