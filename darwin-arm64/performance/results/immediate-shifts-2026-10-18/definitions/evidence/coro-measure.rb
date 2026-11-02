require 'open3'
require 'csv'
require 'digest'
r=File.dirname(__FILE__)
rounds=Integer(ENV.fetch('ROUNDS','15'))
prefix=ENV.fetch('RESULT','coroutines')
fixtures=%w[scalar_leaf spawnwarm pingpong mix]
fixtures=fixtures.select { |v| v.match?(Regexp.new(ENV['FIXTURE_FILTER'])) } if ENV['FIXTURE_FILTER']
variants=%w[baseline candidate control]
guard=File.readlines("#{r}/sources.sha256",chomp:true)+File.readlines("#{r}/coroutines/sources.sha256",chomp:true)
verify=-> { guard.each { |line| hash,path=line.split(/  /,2); abort "changed #{path}" unless Digest::SHA256.file(path).hexdigest==hash } }
verify.call
env=ENV.to_h.reject { |k,_| k.start_with?('MEH','BENCH_','GO') }
File.open("#{r}/#{prefix}-samples.tsv",'w') do |raw|
 raw.puts "fixture\tworkers\tround\tvariant\tns\trss_bytes"
 File.open("#{r}/#{prefix}-summary.tsv",'w') do |summary|
  summary.puts "fixture\tworkers\tvariant\tmedian_ns\tp95_ns\tmedian_rss_bytes\tmax_rss_bytes"
  fixtures.each do |fixture|
   [1,2,4,10].each do |workers|
    samples=variants.to_h { |v|[v,[]] }
    (-2...rounds).each do |round|
     variants.rotate(round%3).each do |v|
      actual=v=='control' ? 'baseline':v
      out,err,status=Open3.capture3(env.merge('MEHPROCS'=>workers.to_s),'gtimeout','-k','5','60',"#{r}/coroutines/#{fixture}-#{actual}",unsetenv_others:true)
      metrics=out.match(/\nbench_time_ns (\d+)\nbench_peak_rss_bytes (\d+)\n\z/)
      valid=case fixture
       when 'mix'; out.start_with?("mix 2000000 -> 4\n")
       when 'scalar_leaf'; out.start_with?("scalar leaf 8000000 -> 86656\n")
       when 'pingpong'; out.start_with?("pingpong 1000000 ok\n")
       when 'spawnwarm'; m=out.match(/\Aspawnwarm 100000 -> 100000 workers (\d+)\n/); m && m[1].to_i>= (workers>1 ? 2:1) && m[1].to_i<=workers
      end
      abort "#{fixture}/#{workers}/#{v}: #{out} #{err}" unless status.success? && err.empty? && metrics && valid
      ns,rss=metrics[1].to_i,metrics[2].to_i
      abort 'invalid metrics' unless ns>0 && rss>0
      if round>=0
       samples[v] << [ns,rss]
       raw.puts [fixture,workers,round,v,ns,rss].join("\t"); raw.flush
      end
     end
    end
    samples.each do |v,data|
     ns,rss=data.map(&:first).sort,data.map(&:last).sort
     line=[fixture,workers,v,ns[rounds/2],ns[(rounds*0.95).ceil-1],rss[rounds/2],rss[-1]].join("\t")
     summary.puts line; summary.flush; puts line
    end
   end
  end
 end
end
verify.call
puts 'coroutine source/program guards, results and metrics passed'
