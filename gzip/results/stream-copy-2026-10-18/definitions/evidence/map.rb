require 'open3'
root='/tmp/meh-decode-refresh-20261018'
%w[stream memory].each do |kind|
 path="#{root}/#{kind}/sample.txt"
 next unless File.exist?(path)
 s=File.read(path); load=s[/Load Address:\s+(0x[0-9a-f]+)/,1].to_i(16)
 nm,status=Open3.capture2('/opt/homebrew/opt/llvm/bin/llvm-nm','-n',"#{root}/#{kind}/profile")
 abort unless status.success?
 symbols=nm.lines.map { |l| m=l.match(/^([0-9a-f]+) [Tt] ([^ .].*)$/); m && [m[1].to_i(16),m[2]] }.compact
 # Leaf sample lines have addresses and no deeper call-graph entries beneath them.
 graph=s.split('Call graph:').last.split('Total number in stack').first.lines
 totals=Hash.new(0)
 graph.each_with_index do |line,i|
  m=line.match(/^(.*?)\b(\d+) (.*?)  \(in .*?\).*?\[(0x[0-9a-f]+)([^\]]*)\]/)
  next unless m
  nextline=graph[i+1]
  # The sampler's graph prefixes mark depth through '|', ':', '+', '!'.
  depth=m[1].length
  next if nextline && nextline.match(/^(.+?)\b\d+ /) && nextline.match(/^(.+?)\b\d+ /)[1].length > depth
  address=m[4].to_i(16)-load+0x100000000
  sym=symbols.reverse.find { |p| p[0]<=address }
  totals[sym ? sym[1] : m[3]]+=m[2].to_i
 end
 File.write("#{root}/#{kind}/mapped-leaves.tsv",totals.sort_by { |k,v| -v }.map { |k,v| "#{v}\t#{k}\n" }.join)
 puts kind
 puts totals.sort_by { |k,v| -v }.first(15).map { |k,v| "#{v}\t#{k}" }
end
