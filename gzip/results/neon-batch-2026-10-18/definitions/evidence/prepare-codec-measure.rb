require 'digest'
root=File.dirname(__FILE__)
s=File.read('/tmp/meh-gzip-neon128-20261018/measure.rb')
s=s.sub("root = '/tmp/meh-gzip-neon128-20261018'", "root = '#{root}'")
s=s.sub('variants = %w[baseline c64 neon128 neon128u]', 'variants = %w[baseline c64 prefix8 prefix16]')
File.write("#{root}/codec-measure.rb",s)
files=Dir.glob("#{root}/stdlib/**/*").select { |p| File.file?(p) }
files+=Dir.glob('/Users/orb/src/meh/{mehc,stdlib}/**/*').select { |p| File.file?(p) && p.match?(/\.(meh|c|h|s|ll)$/) }
files+=Dir.glob('/tmp/meh-compression-audit/{mixed,text,source,random}.input')
files+=Dir.glob('/tmp/meh-compression-corpora/inputs/**/*').select { |p| File.file?(p) }
files+=Dir.glob('/tmp/meh-gzip-overlap-flush-20261018/periodic-*.input')
files+=%w[baseline c64 prefix8 prefix16].map { |p| "#{root}/#{p}" }
files+=['/tmp/meh-auto-inline-20261018/hygienic/fixpoint/third']
File.write("#{root}/sources.sha256",files.sort.map { |p| "#{Digest::SHA256.file(p).hexdigest}  #{p}\n" }.join)
