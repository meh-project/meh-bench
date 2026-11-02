require 'fileutils'
require 'digest'
root=Dir.pwd
work="#{root}/.bench-work/coro-scalar-stores"
out="#{root}/bench/coro/results/scalar-stores-2026-11-02"
FileUtils.mkdir_p(out)
normalise=lambda{|s| s.gsub(work,'EVIDENCE').gsub(root,'SOURCE').gsub(Dir.home,'USERHOME').gsub(%r{TMP:]+},'TMP').gsub(%r{TMP:]+},'TMP')}
copy=lambda do |src,dst|
 FileUtils.mkdir_p(File.dirname(dst));File.write(dst,normalise.call(File.read(src)))
end
files=%w[compilers.sha256 sources.sha256 binaries.sha256 providers.sha256 provenance.txt commands.sh codegen.tsv provider-codegen.tsv focused.diff environment.txt candidate.patch measurement-window.txt comparison.tsv design.md audit-stores.txt profile-summary.tsv verification.txt regression-configs.txt regression-comparison.tsv]
files+=Dir["#{work}/focused-*.dis"].map{|p|File.basename(p)}
files.each{|f| copy.call("#{work}/#{f}","#{out}/#{f}")}
%w[build.sh compiler verify.sh measure.rb collect.sh compare.rb profile.sh profile-finish.sh profile-summary.rb fixpoint.sh inspect.sh regressions.rb archive.rb timing.sh verification-commands.sh instrument.rb prepare-evidence.rb focused.rb provider-inspect.rb regression-comparison.rb].each{|f|copy.call("#{work}/#{f}","#{out}/definitions/#{f}")}
%w[sources.sha256 sources-after.sha256 programs.sha256 normalised.sha256 DONE first.log second.log third.log].each{|f|copy.call("#{work}/fixpoint/#{f}","#{out}/fixpoint/#{f}")}
Dir["#{work}/logs/*"].each{|p|copy.call(p,"#{out}/verification/#{File.basename(p)}")}
%w[first second regressions].each do |set|
 next unless Dir.exist?("#{work}/#{set}")
 %w[samples.tsv summary.tsv binaries.sha256].each{|f|copy.call("#{work}/#{set}/#{f}","#{out}/#{set}/#{f}")}
end
Dir["#{work}/profiles/*"].each{|p|copy.call(p,"#{out}/profiles/#{File.basename(p)}")}
logs=Dir["#{work}/logs/*", "#{work}/{first,second,regressions}/*.{stdout,stderr}","#{work}/fixpoint/*.log"]
File.write("#{out}/raw-logs.sha256",logs.sort.map{|p|"#{Digest::SHA256.file(p).hexdigest}  #{normalise.call(p)}\n"}.join)
Dir["#{work}/*.log"].each{|p|copy.call(p,"#{out}/checks/#{File.basename(p)}")}
