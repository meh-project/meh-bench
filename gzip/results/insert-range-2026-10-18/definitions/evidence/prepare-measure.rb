require 'digest'; require 'fileutils'
root='/tmp/meh-gzip-insert-range-20261018'
source=File.read('/tmp/meh-auto-inline-20261018/located/measure.rb')
source=source.sub("root = '/tmp/meh-auto-inline-20261018/located'", "root = '#{root}'")
File.write("#{root}/measure.rb",source)
FileUtils.mkdir_p("#{root}/programs")
FileUtils.cp("#{root}/baseline", "#{root}/programs/compress-base")
FileUtils.cp("#{root}/candidate", "#{root}/programs/compress-fast")
files=Dir.glob('/Users/orb/src/meh/{mehc,stdlib}/**/*').select { |p| File.file?(p) && p.match?(/\.(meh|c|h|s|ll)$/) }
files += Dir.glob('/tmp/meh-compression-audit/{mixed,text,source,random}.input')
files += Dir.glob('/tmp/meh-compression-corpora/inputs/**/*').select { |p| File.file?(p) }
files += Dir.glob('/tmp/meh-gzip-overlap-flush-20261018/periodic-*.input')
files += Dir.glob("#{root}/programs/*") + ['/tmp/meh-auto-inline-20261018/hygienic/fixpoint/third']
File.write("#{root}/sources.sha256",files.sort.map { |p| "#{Digest::SHA256.file(p).hexdigest}  #{p}\n" }.join)
