require 'csv'
require 'digest'
require 'fileutils'
require 'find'
root = '/Users/orb/src/meh'
base = '/tmp/meh-arm64-resume-20261020/bloat-review'
work = "#{base}/single-bit-branches"
prepared = "#{work}/programmes"
evidence = "#{base}/single-bit-programme-evidence"
report = '/tmp/meh-arm64-single-bit-branches-20261021/bench/selfhost/results/arm64-single-bit-branches-2026-10-21'
raise 'measurement closing guards incomplete' unless File.file?("#{work}/PROGRAMMES_MEASURED")
raise 'existing evidence output' if File.exist?(evidence)
%w[READY compile-warm/COMPLETE measure/COMPLETE].each do |name|
 raise "missing completed stage: #{name}" unless File.file?("#{prepared}/#{name}")
end
%w[programme-static-summary.tsv programme-compile-summary.tsv programme-analysis-policy programme-paired-summary.tsv programme-direct-identities.tsv programme-identity-policy].each do |name|
 raise "missing analysis: #{name}" unless File.file?("#{work}/#{name}")
end
fixtures = File.readlines("#{prepared}/fixtures.txt", chomp: true)
backends = File.readlines("#{prepared}/backends.txt", chomp: true)
raise 'wrong fixture/backend inventory' unless fixtures.size == 13 && fixtures.uniq.size == 13 &&
 backends.sort == %w[baseline-direct darwin-arm64 llvm]
expected = fixtures.product(backends, (1..7).to_a).sort
%w[compile-warm measure].each do |stage|
 rows = CSV.read("#{prepared}/#{stage}/timings.tsv", headers: true, col_sep: "\t")
 raise "#{stage} row inventory differs" unless rows.map { |row| [row.fetch('fixture'), row.fetch('backend'), Integer(row.fetch('sample'))] }.sort == expected
 if stage == 'measure'
  raise 'runtime failure/batch mismatch' unless rows.all? { |row| row.fetch('status') == '0' && row.fetch('batch_count') == '20' }
 end
end
FileUtils.mkdir_p(evidence)
omitted = []
links = []
Find.find(prepared) do |file|
 next if file == prepared
 relative = file.delete_prefix("#{prepared}/")
 if File.symlink?(file)
  links << [relative, File.readlink(file)]
  next
 end
 if File.directory?(file)
  Find.prune if %w[caches cache].include?(File.basename(file))
  next
 end
 next unless File.file?(file)
 magic = File.open(file, 'rb') { |stream| stream.read(8) }
 image = %w[program baseline candidate mehc].include?(File.basename(file)) ||
  file.match?(/\.(o|a|dylib|artifact|bc)$/) ||
  (magic && (magic.start_with?("\x7fELF".b, "!<arch>\n".b) ||
   %w[cffaedfe feedfacf cafebabe cefaedfe feedface bebafeca cafebabf].include?(magic.unpack1('H8'))))
 if image
  omitted << [relative, File.size(file), Digest::SHA256.file(file).hexdigest]
  next
 end
 destination = "#{evidence}/programmes/#{relative}"
 FileUtils.mkdir_p(File.dirname(destination))
 FileUtils.cp(file, destination)
end
CSV.open("#{evidence}/omitted-images.tsv", 'w', col_sep: "\t") do |csv|
 csv << %w[file bytes sha256]
 omitted.sort.each { |row| csv << row }
end
CSV.open("#{evidence}/omitted-symlinks.tsv", 'w', col_sep: "\t") do |csv|
 csv << %w[file target]
 links.sort.each { |row| csv << row }
end
Dir.glob("#{work}/programme-*").select { |file| File.file?(file) }.each { |file| FileUtils.cp(file, evidence) }
%w[PROGRAMMES_MEASURED].each { |name| FileUtils.cp("#{work}/#{name}", evidence) }
FileUtils.cp("#{work}/wider/tools.sha256", "#{evidence}/actual-tools.sha256")
FileUtils.cp("#{work}/focused-v2/current-inputs-after.sha256", "#{evidence}/candidate-source.sha256")
FileUtils.cp("#{work}/measurement-drivers.sha256", "#{evidence}/compiler-tools.sha256")
FileUtils.cp("#{work}/focused-v2/changed-test-inputs.tsv", "#{evidence}/focused-width-input-transition.tsv")
%w[measure-single-bit-programmes.sh summarise-single-bit-programmes.rb compare-single-bit-images.rb].each { |name| FileUtils.cp("#{base}/#{name}", evidence) }
FileUtils.cp('/tmp/meh-arm64-resume-20261019/summarise-pairs.rb', evidence)
FileUtils.cp(__FILE__, evidence)
FileUtils.mkdir_p("#{evidence}/harness")
%w[run.sh medians.awk].each { |name| FileUtils.cp("#{root}/bench/darwin-arm64/performance/#{name}", "#{evidence}/harness/#{name}") }
FileUtils.cp("#{root}/bench/selfhost/phase-summary.awk", "#{evidence}/harness/phase-summary.awk")
File.write("#{evidence}/archive-policy", "Complete thirteen-workload preparation, seven rotating instrumented compilation profiles and seven ordinary runtime samples of twenty executions, all three backend roles. Every per-workload row retained. Dependency caches omitted; standalone images omitted with size/SHA identities. Instrumented compilation and ordinary compiler throughput are distinct; job RSS is neither direct programme/root/tree residency nor heap bytes. Separate root/tree/section/frame captures remain pending. No automatic promotion.\n")
files = Dir.glob("#{evidence}/**/*", File::FNM_DOTMATCH).select { |file| File.file?(file) }.sort
File.write("#{evidence}/SHA256SUMS", files.map { |file| "#{Digest::SHA256.file(file).hexdigest}  #{file.delete_prefix("#{evidence}/")}\n" }.join)
raise 'tar failed' unless system('tar', '-czf', "#{report}/programme-evidence.tar.gz", '-C', evidence, '.')
check = "#{base}/single-bit-programme-archive-check"
raise 'existing extraction directory' if File.exist?(check)
FileUtils.mkdir_p(check)
raise 'extract failed' unless system('tar', '-xzf', "#{report}/programme-evidence.tar.gz", '-C', check)
Dir.chdir(check) do
 raise 'inner manifest differs' unless system('shasum', '-a', '256', '-c', 'SHA256SUMS', out: "#{base}/single-bit-programme-archive-verification.log")
end
{'programme-static-summary.tsv'=>'programme-static-summary.tsv',
 'programme-compile-summary.tsv'=>'programme-compile-summary.tsv',
 'programme-paired-summary.tsv'=>'programme-runtime-summary.tsv',
 'programme-analysis-policy'=>'programme-analysis-policy'}.each do |source, target|
 FileUtils.cp("#{work}/#{source}", "#{report}/#{target}")
end
puts "Archived and verified #{files.size} programme evidence files; #{omitted.size} omitted image identities retained"
