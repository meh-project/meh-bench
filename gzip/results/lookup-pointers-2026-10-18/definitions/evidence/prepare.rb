require 'fileutils'
root=File.dirname(__FILE__)
old='/tmp/meh-inflate-tables-20261018'
%w[measure.rb report.rb prepare-inputs.rb].each { |f| FileUtils.cp(old+'/'+f,root+'/'+f) }
FileUtils.mkdir_p(root+'/coroutine')
FileUtils.cp(old+'/coroutine/main.meh',root+'/coroutine/main.meh')
FileUtils.cp_r('/Users/orb/src/meh/stdlib',root+'/stdlib')
source=File.read(root+'/stdlib/deflate/inflate.meh')
File.write(root+'/inflate-baseline.meh',source)
start=source.index('fn dfdeflateInflateCodes(')
stop=source.index('// dfdeflateInflateDynamic',start)
body=source[start...stop]
%w[lbase lextra dbase dextra].each do |name|
  body=body.sub("\tbraddr = rawAddr(br)","\t#{name}items = rawLoadPtr(rawAddr(#{name}), 24)\n\tbraddr = rawAddr(br)")
  body=body.gsub(/\b#{name}\[(lc|d)\]/) { "rawLoad64(#{name}items, #{$1} * 8)" }
end
source[start...stop]=body
File.write(root+'/stdlib/deflate/inflate.meh',source)
File.write(root+'/inflate-pointers.meh',source)
