require 'digest'
root=File.dirname(__FILE__)
s=File.read('/tmp/meh-gzip-neon-batch-20261018/codec-measure.rb')
s=s.sub("root = '/tmp/meh-gzip-neon-batch-20261018'", "root = '#{root}'")
s=s.sub('variants = %w[baseline c64 prefix8 prefix16]', 'variants = %w[baseline shared packed combined]')
File.write("#{root}/measure.rb",s)
files=Dir.glob("#{root}/stdlib/**/*").select { |p| File.file?(p) }
files+=Dir.glob('/Users/orb/src/meh/{mehc,stdlib}/**/*').select { |p| File.file?(p) && p.match?(/\.(meh|c|h|s|ll)$/) }
files+=Dir.glob('/tmp/meh-compression-audit/{mixed,text,source,random}.input')
files+=Dir.glob('/tmp/meh-compression-corpora/inputs/**/*').select { |p| File.file?(p) }
files+=Dir.glob('/tmp/meh-gzip-overlap-flush-20261018/periodic-*.input')
files+=%w[baseline shared packed combined].map { |p| "#{root}/#{p}" }
files+=Dir.glob("#{root}/tokens-*.meh")
files+=['/tmp/meh-auto-inline-20261018/hygienic/fixpoint/third']
File.write("#{root}/sources.sha256",files.sort.map { |p| "#{Digest::SHA256.file(p).hexdigest}  #{p}\n" }.join)
