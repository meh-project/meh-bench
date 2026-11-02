require 'digest'
r=File.dirname(__FILE__)
s=File.read('/tmp/meh-gzip-insert-words-20261018/locals-measure.rb')
s=s.sub("root = '/tmp/meh-gzip-insert-words-20261018'", "root = '#{r}'")
s=s.sub('variants = %w[baseline locals control]', 'variants = %w[baseline candidate control]')
File.write("#{r}/measure.rb",s)
files=Dir.glob('/Users/orb/src/meh/{mehc,stdlib}/**/*').select { |p| File.file?(p) && p.match?(/\.(meh|c|h|s|ll)$/) }
files+=Dir.glob('/tmp/meh-compression-audit/{mixed,text,source,random}.input')
files+=Dir.glob('/tmp/meh-compression-corpora/inputs/**/*').select { |p| File.file?(p) }
files+=Dir.glob('/tmp/meh-gzip-overlap-flush-20261018/periodic-*.input')
files+=%w[baseline candidate first second third].map { |v| "#{r}/#{v}" }
files+=['/tmp/meh-auto-inline-20261018/hygienic/fixpoint/third']
File.write("#{r}/sources.sha256",files.sort.map { |p| "#{Digest::SHA256.file(p).hexdigest}  #{p}\n" }.join)
