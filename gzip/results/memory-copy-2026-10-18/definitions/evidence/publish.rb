require 'fileutils'
require 'digest'
require 'open3'
root=File.dirname(__FILE__)
repo='/Users/orb/src/meh'
dest=repo+'/bench/gzip/results/memory-copy-2026-10-18'
%w[inflate_copy.meh inflate_copy_test.sh].each { |f| FileUtils.cp(repo+'/tests/gzip/'+f,root+'/'+f) }
FileUtils.cp(repo+'/stdlib/deflate/inflate.meh',root+'/inflate-final.meh')
FileUtils.cp(repo+'/tests/gzip/gzip_differential_test.sh',root+'/gzip_differential_test.sh')
patch,err,status=Open3.capture3('git','diff','--','stdlib/deflate/inflate.meh','tests/gzip/gzip_differential_test.sh',:chdir=>repo)
abort err unless status.success?
File.write(root+'/source.patch',patch)
counts=Dir.glob(root+'/**/*samples.tsv').sort.map { |p| [p.sub(root+'/', ''),File.foreach(p).count-1] }
File.write(root+'/sample-counts.tsv',"cohort\ttimed_executions\n"+counts.map { |r| r.join("\t")+"\n" }.join+"TOTAL\t#{counts.map(&:last).inject(0,:+)}\n")
File.write(root+'/experiment-notes.txt', <<~TEXT)
  All timed executions validate output hashes. Warmups are excluded from sample-counts.tsv.
  Initial table-object, copy-only, word-copy and compact-copy trials are not final production builds.
  Final ordinary source: inflate-final.meh, identical to inflate-leaf-copy.meh.
  Final ordinary binary: production-final; final coroutine binary: coroutine-leaf.
  Coroutine final-symbols __text is verified identical to coroutine-leaf.
  The salted guard reference is the final permanent test, run in final-guarded-salted.log.
  Full early differential suites test compact-copy; final core codec and streaming suites test leaf-copy.
  A privacy probe intentionally fails to call the private helper from an ordinary module.
  The tests instead add a temporary trusted public wrapper inside a copied stdlib.
  The initial compression text-identity assertion found retained decoder code in the static encoder executable.
  This was investigated and replaced with explicit ordinary compression timing and exact output checks.
  Standalone Go comparison is separately retained; final canonical Go uses the repository module build.
  No builds, profiles or report bootstraps overlap timed cohorts.
  No scheduler or compiler source change is retained in this phase.
TEXT
prefixes=%w[production-confirmed production-small-confirmed coroutine-confirmed coroutine-small-confirmed compress-confirmed compress-alice-confirmed]
prefixes.each do |prefix|
  Dir.glob(root+'/'+prefix+'-*-paired.tsv').each { |f| FileUtils.cp(f,dest) }
end
FileUtils.cp(root+'/comparison/summary.tsv',dest+'/comparison-summary.tsv')
FileUtils.cp(root+'/code-identities.tsv',dest)
FileUtils.cp(root+'/sample-counts.tsv',dest)
FileUtils.cp(root+'/inputs.tsv',dest)
files=Dir.glob(root+'/**/*').select do |path|
  rel=path.sub(root+'/', '')
  File.file?(path) && !rel.match(/\A(?:cache|go-cache|stdlib|inputs)\//) &&
    (File.extname(path).match(/\A\.(?:rb|sh|meh|tsv|log|txt|sha256|stdout|stderr|disassembly|patch|mod|cpp|go)\z/) || rel=='wrapper')
end.map { |p| p.sub(root+'/', '') }.sort
tar,err,status=Open3.capture3('tar','-czf',dest+'/evidence.tar.gz','-C',root,*files)
abort tar+err unless status.success?
rows=Dir.children(dest).reject { |f| f=='SHA256SUMS' }.sort.map { |f| Digest::SHA256.file(dest+'/'+f).hexdigest+'  '+f+"\n" }
File.write(dest+'/SHA256SUMS',rows.join)
puts "#{files.length} archived text files; #{counts.map(&:last).inject(0,:+)} timed executions"
