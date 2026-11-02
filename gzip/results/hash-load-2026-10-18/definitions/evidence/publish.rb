require 'fileutils'
require 'digest'
require 'csv'
r=File.dirname(__FILE__)
d='/Users/orb/src/meh/bench/gzip/results/hash-load-2026-10-18'
e="#{r}/evidence"
FileUtils.mkdir_p([d,e,"#{e}/comparison"])
Dir.glob("#{r}/*").each do |p|
 next unless File.file?(p) && p.match?(/\.(rb|sh|meh|tsv|log|sha256|txt|disassembly)$/)
 FileUtils.cp(p,e)
end
Dir.glob("#{r}/comparison/*").each do |p|
 next unless File.file?(p) && p.match?(/\.(rb|sh|tsv|log|sha256|txt)$/)
 FileUtils.cp(p,"#{e}/comparison")
end
FileUtils.cp('/Users/orb/src/meh/bench/gzip/compare/meh/compress.meh',e)
FileUtils.cp('/Users/orb/src/meh/tests/gzip/guard.c',e)
FileUtils.cp('/Users/orb/src/meh/tests/gzip/match_insert.meh',e)
FileUtils.cp('/Users/orb/src/meh/stdlib/deflate/tokens.meh',"#{e}/tokens-retained.meh")
%w[compress.go compress.cpp versions.txt go-sources.sha256].each do |f|
 FileUtils.cp("/tmp/meh-gzip-competition-20261018/evidence/#{f}","#{e}/comparison")
end
Dir.glob("#{r}/*.tsv").each { |p| FileUtils.cp(p,d) }
%w[comparison-samples.tsv comparison-summary.tsv].each { |f| FileUtils.cp("#{r}/comparison/#{f}",d) }
expected={'pilot-samples.tsv'=>1320,'confirmed-samples.tsv'=>6600,'locals-pilot-samples.tsv'=>990,'locals-confirmed-samples.tsv'=>4950,'tail-samples.tsv'=>3375,'comparison-samples.tsv'=>990}
expected.each do |name,n|
 rows=CSV.read("#{d}/#{name}",headers:true,col_sep:"\t")
 abort "sample count #{name}: #{rows.length}" unless rows.length==n
 puts "#{name}: #{n} samples"
end
abort 'archive failed' unless system('tar','-czf',"#{d}/evidence.tar.gz",'-C',e,'.')
File.open("#{d}/SHA256SUMS",'w') do |f|
 Dir.children(d).sort.each do |name|
  next if name=='SHA256SUMS'
  f.puts "#{Digest::SHA256.file("#{d}/#{name}").hexdigest}  #{name}"
 end
end
