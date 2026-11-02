require 'fileutils'
require 'digest'
require 'open3'
root=File.dirname(__FILE__)
repo='/Users/orb/src/meh'
dest=repo+'/bench/gzip/results/stream-interfaces-2026-10-18'
FileUtils.cp('/tmp/meh-inflate-lookups-20261018/inputs.tsv',root+'/inputs.tsv')
FileUtils.mkdir_p(root+'/fixtures')
%w[meh/gunzip_stream.meh go/gunzip_stream/main.go cpp/gunzip_stream.cpp go/go.mod].each do |f|
 FileUtils.cp(repo+'/bench/gzip/compare/'+f,root+'/fixtures/'+f.gsub('/','-'))
end
%w[gzip/incremental.meh gzip/stream.meh gzip/gzip.meh io/io.meh os/os.meh].each do |f|
 FileUtils.cp(repo+'/stdlib/'+f,root+'/fixtures/'+f.gsub('/','-'))
end
File.write(root+'/experiment-notes.txt', <<~TEXT)
  Initial temporary reader raw operations required an unsafe free helper.
  A method-level unsafe attribute was rejected by the existing grammar.
  Both diagnostic-only build failures are preserved and precede all timing cohorts.
  Final preloaded reader uses a bounded memcpy bridge, avoiding a slow scalar-copy confound.
  A count-only smoke run overlaps validation, is excluded from timing tables and supports only source counts.
  All ordinary timing cohorts run after validation and all builds finish.
  Canonical fixtures share complete streaming decode/checksum and discard-output scope.
  Diagnostic direct-copy and preload variants are not retained production optimisations.
  CPU-model metadata required read-only sandbox elevation; no benchmark requires that elevation.
  Source and executable guards pass. Every decode verifies count and checked gzip trailer.
TEXT
names=%w[confirmed-summary.tsv comparison-summary.tsv inputs.tsv]
names.each { |f| FileUtils.cp(root+'/'+f,dest) }
counts=Dir.glob(root+'/*samples.tsv').map { |p| [File.basename(p),File.foreach(p).count-1] }
File.write(root+'/sample-counts.tsv',"cohort\ttimed_executions\n"+counts.map { |r| r.join("\t")+"\n" }.join+"TOTAL\t#{counts.map(&:last).inject(0,:+)}\n")
FileUtils.cp(root+'/sample-counts.tsv',dest)
files=Dir.glob(root+'/**/*').select do |p|
 rel=p.sub(root+'/', '')
 File.file?(p) && !rel.start_with?('go-cache/') && File.extname(p).match(/\A\.(?:rb|sh|meh|c|cpp|go|mod|tsv|txt|sha256|log|stdout|stderr)\z/)
end.map { |p| p.sub(root+'/', '') }.sort
out,err,status=Open3.capture3('tar','-czf',dest+'/evidence.tar.gz','-C',root,*files)
abort out+err unless status.success?
files=Dir.children(dest).reject { |f| f=='SHA256SUMS' }.sort
File.write(dest+'/SHA256SUMS',files.map { |f| Digest::SHA256.file(dest+'/'+f).hexdigest+'  '+f+"\n" }.join)
puts "#{counts.map(&:last).inject(0,:+)} timed executions"
