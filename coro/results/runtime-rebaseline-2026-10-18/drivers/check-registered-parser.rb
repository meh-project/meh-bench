require 'open3'
work='/tmp/meh-codegen-overhaul/coro-loop-cache'
s=File.read(work+'/measure-registered-rebaseline.sh')
parser=s[/awk -v sample=.*? '\n(.*?)\n\s*' "\$prefix[.]stdout"/m,1]
raise 'parser not found' unless parser
body="bench_time_ns 1000\nbench_peak_rss_bytes 1048576\n"
[
 ['fanout',1,"fanout 1000 -> 1000\n"+body,true],
 ['spawnwarm',2,"spawnwarm 1000 -> 1000 workers 2\n"+body,true],
 ['spawnwarm',2,"spawnwarm 1000 -> 1000 workers 1\n"+body,false],
 ['spawnwarm',2,"spawnwarm 1000 -> 1000 workers 2.0\n"+body,false],
 ['fanout',1,"fanout 1000 -> 999\n"+body,false],
 ['fanout',1,"fanout 1000 -> 1000\n"+body.sub('1000\n','-1\n'),false],
 ['fanout',1,"fanout 1000 -> 1000\n"+body+"extra\n",false]
].each_with_index do |(fixture,workers,input,expected),i|
 # The malformed-duration case uses a real newline replacement.
 input="fanout 1000 -> 1000\nbench_time_ns -1\nbench_peak_rss_bytes 1048576\n" if i==5
 stdout,stderr,status=Open3.capture3('awk','-v','sample=1','-v',"fixture=#{fixture}",'-v','tasks=1000','-v',"workers=#{workers}",'-v','variant=candidate',parser,stdin_data:input)
 raise "unexpected parser result #{i}" unless status.success? == expected
 raise 'missing parsed row' if expected && stdout.lines.size!=1
end
puts 'Registered parser accepts both valid formats and rejects wrong counts, worker reports, durations and extra lines'
