out=File.dirname(__FILE__)
mode=ARGV.fetch(0)
source=File.read("#{out}/match-baseline.meh")
body=source[/^fn dfdeflateMatchLenRaw\(.*?^\}/m]; abort 'missing matcher' unless body
source=source.sub(body,"@impl c dfdeflateMatchLenRaw \"match_probe.c\"\nextern fn dfdeflateMatchLenRaw(items:uint64, pos:int64, off:int64, limit:int64) int64")
File.write("#{out}/stdlib/deflate/match.meh",source)
if mode=='c64'
 code="#define MATCH_NEON 0\n"+File.read('/tmp/meh-gzip-neon128-20261018/match_wide.c')
else
 code="#define MATCH_NAME dfdeflateMatchLenRaw\n#define USE_NEON 1\n#define PREFIX_GATE #{mode=='prefix8' ? 1:2}\n"+File.read("#{out}/match_batch_codec.c")
end
File.write("#{out}/stdlib/deflate/match_probe.c",code)
File.write("#{out}/codec-#{mode}.c",code)
