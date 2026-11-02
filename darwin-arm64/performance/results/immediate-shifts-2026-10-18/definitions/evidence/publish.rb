require 'fileutils'
require 'digest'
require 'csv'
r=File.dirname(__FILE__)
d='/Users/orb/src/meh/bench/darwin-arm64/performance/results/immediate-shifts-2026-10-18'
e="#{r}/evidence"
FileUtils.rm_rf(e)
FileUtils.mkdir_p(e)
Dir.glob("#{r}/**/*").each do |p|
 next unless File.file?(p)
 rel=p.sub("#{r}/",'')
 next if File.basename(p)=='disassembly.txt'
 next if rel.start_with?('evidence/') || rel.split('/').any? { |c|c.include?('cache') || c=='compilers' }
 next unless p.match?(/\.(rb|sh|meh|tsv|log|sha256|txt|patch|expected|stdout|stderr|status|disassembly)$/) || %w[stdout stderr].include?(File.basename(p))
 to="#{e}/#{rel}"; FileUtils.mkdir_p(File.dirname(to)); FileUtils.cp(p,to)
end
Dir.glob("#{r}/*.tsv").each { |p|FileUtils.cp(p,d) }
{'pilot-samples.tsv'=>990,'confirmed-samples.tsv'=>4950,'coroutines-samples.tsv'=>720}.each do |name,n|
 rows=CSV.read("#{d}/#{name}",headers:true,col_sep:"\t")
 abort "#{name}: #{rows.length}" unless rows.length==n
 puts "#{name}: #{n} samples"
end
abort 'archive failed' unless system('tar','-czf',"#{d}/evidence.tar.gz",'-C',e,'.')
File.open("#{d}/SHA256SUMS",'w') do |f|
 Dir.children(d).sort.each do |name|
  next if name=='SHA256SUMS'
  f.puts "#{Digest::SHA256.file("#{d}/#{name}").hexdigest}  #{name}"
 end
end
