require 'open3'; require 'digest'
root=File.dirname(__FILE__)
inputs=Dir['/tmp/meh-compression-audit/{mixed,text,source,random}.input'].sort+
 Dir['/tmp/meh-compression-corpora/inputs/**/*'].select { |p| File.file?(p) }.sort+
 Dir['/tmp/meh-gzip-overlap-flush-20261018/periodic-*.input'].sort
environment=ENV.to_h.reject { |k,_| k.start_with?('MEH','BENCH_','GO') }
File.open("#{root}/match-distribution.tsv",'w') do |table|
 table.puts "input\tcalls\ttotal_length\tlength_lt8\tlength8_15\tlength16_31\tlength32_63\tlength64_127\tlength128_257\tlength258\tlimit_lt8"
 inputs.each do |input|
  output="#{root}/profile.gz"
  stdout,stderr,status=Open3.capture3(environment,"#{root}/profile",input,output,unsetenv_others:true)
  File.open("#{root}/profile-runs.log",'a') { |f| f.puts input,stdout,stderr }
  matches=stderr.lines.select { |l| l.start_with?('match_profile ') }
  abort "profile: #{stdout} #{stderr}" unless status.success? && matches.size==1 && stdout.match?(/\A\d+\n\z/)
  values=matches.first.split.drop(1).map { |x| Integer(x) }
  abort 'bad counter accounting' unless values.length==10 && values[2..8].sum==values[0]
  abort 'bad length accounting' unless values[1]<=values[0]*258
  decoded,err,decoded_status=Open3.capture3('gzip','-cd',output)
  abort "decode: #{err}" unless decoded_status.success? && err.empty? && decoded.b==File.binread(input)
  _,err,baseline_status=Open3.capture3(environment,"#{root}/baseline",input,"#{root}/profile-base.gz",unsetenv_others:true)
  abort "baseline: #{err}" unless baseline_status.success?
  abort 'profile changed compressed bytes' unless Digest::SHA256.file(output).hexdigest==Digest::SHA256.file("#{root}/profile-base.gz").hexdigest
  table.puts [input,*values].join("\t"); table.flush
 end
end
puts File.read("#{root}/match-distribution.tsv")
