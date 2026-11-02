root='/Users/orb/src/meh'
out=File.dirname(__FILE__)
mode=ARGV.fetch(0)
%w[deflate gzip].each do |mod|
 source=File.read("#{out}/#{mod}-#{mode=='combined' ? 'combined' : 'baseline'}.meh")
 if mode=='tail'
  name=mod=='deflate' ? 'dfdeflateMatchLenRaw' : 'matchLenRaw'
  old=source[/^fn #{name}\(.*?^\}/m]
  fresh=old.sub("\tdist = pos - off\n",'')
  a=fresh.index("\tfor l < limit\n"); b=fresh.index("\tret l\n",a)
  fresh[a...b]="\t// Immutable overlapping ranges use the same candidate address.\n\tfor l < limit\n\t{\n\t\tif rawLoad8(items, pos + l) != rawLoad8(items, off + l) { break }\n\t\tl = l + 1\n\t}\n"
  source=source.sub(old,fresh)
 elsif mode!='combined' && mode!='baseline'
  abort 'unknown variant'
 end
 File.write("#{root}/stdlib/#{mod}/match.meh",source)
 File.write("#{out}/#{mod}-#{mode}.meh",source) unless mode=='baseline' || mode=='combined'
end
