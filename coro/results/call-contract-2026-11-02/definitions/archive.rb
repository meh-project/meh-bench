require 'fileutils'
require 'digest'
root=Dir.pwd
work="#{root}/.bench-work/coro-call-contract"
out="#{root}/bench/coro/results/call-contract-2026-11-02"
FileUtils.mkdir_p(out)
normalise=lambda{|s| s.gsub(work,'EVIDENCE').gsub(root,'SOURCE').gsub(Dir.home,'USERHOME').gsub(%r{TMP:]+},'TMP').gsub(%r{TMP:]+},'TMP')}
files=%w[compilers.sha256 sources.sha256 binaries.sha256 providers.sha256 provenance.txt commands.sh codegen.tsv environment.txt machine-verification.txt metadata-verification.txt candidate.patch measurement-window.txt comparison.tsv frame-audit.md profile-summary.tsv verification.txt regression-configs.txt regression-comparison.tsv]
files += Dir["#{work}/{control,candidate}-coro*.dis"].map{|p|File.basename(p)}
files.each{|f|File.write("#{out}/#{f}", normalise.call(File.read("#{work}/#{f}")))}
FileUtils.mkdir_p("#{out}/definitions")
%w[build.sh compiler verify.sh verify-initial.sh measure.rb collect.sh compare.rb profile.sh profile-summary.rb fixpoint.sh inspect.sh regressions.rb archive.rb timing.sh verification-commands.sh].each{|f|File.write("#{out}/definitions/#{f}",normalise.call(File.read("#{work}/#{f}")))}
FileUtils.mkdir_p("#{out}/fixpoint")
%w[sources.sha256 sources-after.sha256 programs.sha256 normalised.sha256 DONE].each{|f|File.write("#{out}/fixpoint/#{f}",normalise.call(File.read("#{work}/fixpoint/#{f}")))}
FileUtils.mkdir_p("#{out}/verification")
logs=Dir["#{work}/logs/{native-*,llvm-*,darwin_arm64*,coro_context*,morestack*,verification*,machine-execution*,metadata-assets*}"]
logs.each{|p|File.write("#{out}/verification/#{File.basename(p)}",normalise.call(File.read(p)))}
%w[first second regressions].each do |set|
 next unless Dir.exist?("#{work}/#{set}")
 FileUtils.mkdir_p("#{out}/#{set}")
 %w[samples.tsv summary.tsv binaries.sha256].each{|f|File.write("#{out}/#{set}/#{f}",normalise.call(File.read("#{work}/#{set}/#{f}")))}
end
FileUtils.mkdir_p("#{out}/profiles")
Dir["#{work}/profiles/*"].each{|p|File.write("#{out}/profiles/#{File.basename(p)}",normalise.call(File.read(p)))}
logs=Dir["#{work}/logs/*", "#{work}/{first,second,regressions}/*.{stdout,stderr}","#{work}/fixpoint/*.log"]
File.write("#{out}/raw-logs.sha256",logs.sort.map{|p|"#{Digest::SHA256.file(p).hexdigest}  #{normalise.call(p)}\n"}.join)
