work=ARGV.fetch(0)
puts "variant\trepeat\tthread_samples\tprepare_run_stack_samples\tprepare_start_stack_samples"
%w[control candidate].each do |v|
 1.upto(6) do |n|
  path="#{work}/profiles/#{v}-#{n}.sample.txt"
  next unless File.file?(path)
  text=File.read(path)
  graph=text.split("Call graph:\n",2).last.split('Total number in stack',2).first
  total=graph.scan(/^\s*(\d+) Thread_/).flatten.map(&:to_i).sum
  counts=%w[coroPrepareRun coroPrepareStart].map{|name|graph.scan(/^[\s+!:|]*(\d+) mehfn\.#{name}\b/).flatten.map(&:to_i).sum}
  puts ([v,n,total]+counts).join("\t")
 end
end
