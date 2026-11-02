out=File.dirname(__FILE__)
source=File.read("#{out}/match-baseline.meh")
body=source[/^fn dfdeflateMatchLenRaw\(.*?^\}/m]
abort 'missing matcher' unless body
source=source.sub(body,"@impl c dfdeflateMatchLenRaw \"match_wide.c\"\nextern fn dfdeflateMatchLenRaw(items:uint64, pos:int64, off:int64, limit:int64) int64")
File.write("#{out}/stdlib/deflate/match.meh",source)
mode=Integer(ARGV.fetch(0))
File.write("#{out}/stdlib/deflate/match_wide.c", "#define MATCH_NEON #{mode}\n"+File.read("#{out}/match_wide.c"))
