require 'digest'
root=File.dirname(__FILE__)
s=File.read("#{root}/confirm.rb").sub('variants = %w[baseline shared values control]', 'variants = %w[baseline locals control]')
File.write("#{root}/locals-measure.rb",s)
files=Dir.glob("#{root}/stdlib/**/*").select { |p| File.file?(p) }
files+=Dir.glob('/Users/orb/src/meh/{mehc,stdlib}/**/*').select { |p| File.file?(p) && p.match?(/\.(meh|c|h|s|ll)$/) }
files+=Dir.glob('/tmp/meh-compression-audit/{mixed,text,source,random}.input')
files+=Dir.glob('/tmp/meh-compression-corpora/inputs/**/*').select { |p| File.file?(p) }
files+=Dir.glob('/tmp/meh-gzip-overlap-flush-20261018/periodic-*.input')
files+=%w[baseline shared packed combined values locals].map { |p| "#{root}/#{p}" }
files+=Dir.glob("#{root}/tokens-*.meh")
files+=['/tmp/meh-auto-inline-20261018/hygienic/fixpoint/third']
File.write("#{root}/sources.sha256",files.sort.map { |p| "#{Digest::SHA256.file(p).hexdigest}  #{p}\n" }.join)
