require 'digest'
root=File.dirname(__FILE__)
s=File.read("#{root}/measure.rb").sub('variants = %w[baseline shared packed combined]', 'variants = %w[baseline shared values control]')
s=s.sub('"#{root}/#{variant}", input, output','"#{root}/#{variant == \'control\' ? \'baseline\' : variant}", input, output')
File.write("#{root}/confirm.rb",s)
files=Dir.glob("#{root}/stdlib/**/*").select { |p| File.file?(p) }
files+=Dir.glob('/Users/orb/src/meh/{mehc,stdlib}/**/*').select { |p| File.file?(p) && p.match?(/\.(meh|c|h|s|ll)$/) }
files+=Dir.glob('/tmp/meh-compression-audit/{mixed,text,source,random}.input')
files+=Dir.glob('/tmp/meh-compression-corpora/inputs/**/*').select { |p| File.file?(p) }
files+=Dir.glob('/tmp/meh-gzip-overlap-flush-20261018/periodic-*.input')
files+=%w[baseline shared packed combined values].map { |p| "#{root}/#{p}" }
files+=Dir.glob("#{root}/tokens-*.meh")
files+=['/tmp/meh-auto-inline-20261018/hygienic/fixpoint/third']
File.write("#{root}/sources.sha256",files.sort.map { |p| "#{Digest::SHA256.file(p).hexdigest}  #{p}\n" }.join)
