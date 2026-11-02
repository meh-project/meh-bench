require 'fileutils'
require 'digest'
require 'open3'
root=File.dirname(__FILE__)
repo='/Users/orb/src/meh'
dest=repo+'/bench/gzip/results/lookup-pointers-2026-10-18'
FileUtils.cp(repo+'/stdlib/deflate/inflate.meh',root+'/inflate-final.meh')
FileUtils.cp(repo+'/stdlib/deflate/inflate_tables.meh',root+'/inflate_tables.meh')
FileUtils.cp(repo+'/tests/gzip/codec_regressions.meh',root+'/codec_regressions.meh')
patch,err,status=Open3.capture3('git','diff','--','stdlib/deflate/inflate.meh','tests/gzip/codec_regressions.meh',:chdir=>repo)
abort err unless status.success?
File.write(root+'/source.patch',patch)
counts=Dir.glob(root+'/**/*samples.tsv').sort.map { |p| [p.sub(root+'/', ''),File.foreach(p).count-1] }
File.write(root+'/sample-counts.tsv',"cohort\ttimed_executions\n"+counts.map { |r| r.join("\t")+"\n" }.join+"TOTAL\t#{counts.map(&:last).inject(0,:+)}\n")
File.write(root+'/experiment-notes.txt', <<~TEXT)
  Baseline is 07216043; compiler and runtime source are unchanged.
  The private pointer pilot and final root-path candidate have identical __text hashes.
  Final ordinary candidate is production-final; joined-task candidate is coroutine-final.
  All final differential and streaming/tar suites pass on native and LLVM.
  Initial added-test loop comments exposed an existing parser syntax restriction; comments moved above loops.
  Initial error assertions expected the internal gzip prefix; corrected to the public raw API's deflate prefix.
  These test-only failures precede the successful full verification and final timings; logs are retained.
  No functional decoder failure occurs in the valid final test or timing cohorts.
  Timed rows exclude warmups and are counted in sample-counts.tsv.
  No build, profile or bootstrap report overlaps ordinary timings.
  Source, input, executable and output guards pass for every cohort.
  Stream interface diagnostics have separate results and do not modify streaming source.
TEXT
prefixes=%w[production-confirmed production-small-confirmed coroutine-confirmed coroutine-small-confirmed compress-confirmed compress-period5-confirmed]
prefixes.each do |prefix|
 Dir.glob(root+'/'+prefix+'-*-paired.tsv').each { |f| FileUtils.cp(f,dest) }
end
%w[code-identities.tsv sample-counts.tsv inputs.tsv].each { |f| FileUtils.cp(root+'/'+f,dest) }
files=Dir.glob(root+'/**/*').select do |path|
 rel=path.sub(root+'/', '')
 File.file?(path) && !rel.match(/\A(?:cache|stdlib|inputs)\//) &&
 (File.extname(path).match(/\A\.(?:rb|sh|meh|tsv|log|txt|sha256|stdout|stderr|disassembly|patch)\z/) || rel=='wrapper')
end.map { |p| p.sub(root+'/', '') }.sort
out,err,status=Open3.capture3('tar','-czf',dest+'/evidence.tar.gz','-C',root,*files)
abort out+err unless status.success?
files=Dir.children(dest).reject { |f| f=='SHA256SUMS' }.sort
File.write(dest+'/SHA256SUMS',files.map { |f| Digest::SHA256.file(dest+'/'+f).hexdigest+'  '+f+"\n" }.join)
puts "#{files.length} published files, #{counts.map(&:last).inject(0,:+)} timed executions"
