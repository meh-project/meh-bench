require 'digest'
root=File.dirname(__FILE__)
s=File.read('/tmp/meh-gzip-insert-range-20261018/measure.rb')
s=s.sub("root = '/tmp/meh-gzip-insert-range-20261018'", "root = '#{root}'")
s=s.sub('variants = %w[base fast]', 'variants = %w[baseline c64 neon128 neon128u]')
s=s.sub('"#{root}/programs/compress-#{variant}"', '"#{root}/#{variant}"')
File.write("#{root}/measure.rb",s)
files=Dir.glob("#{root}/stdlib/**/*").select { |p| File.file?(p) }
files+=Dir.glob('/Users/orb/src/meh/mehc/**/*.meh')
files+=Dir.glob('/tmp/meh-compression-audit/{mixed,text,source,random}.input')
files+=Dir.glob('/tmp/meh-compression-corpora/inputs/**/*').select { |p| File.file?(p) }
files+=Dir.glob('/tmp/meh-gzip-overlap-flush-20261018/periodic-*.input')
files+=%w[baseline c64 neon128 neon128u].map { |p| "#{root}/#{p}" }
files+=['/tmp/meh-auto-inline-20261018/hygienic/fixpoint/third']
File.write("#{root}/sources.sha256", files.sort.map { |p| "#{Digest::SHA256.file(p).hexdigest}  #{p}\n" }.join)
