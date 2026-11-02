require 'csv'
require 'digest'
require 'fileutils'
require 'find'
require 'open3'
base = '/tmp/meh-arm64-resume-20261020/bloat-review'
work = "#{base}/single-bit-branches"
source = "#{work}/runtime-confirmation"
evidence = "#{base}/single-bit-runtime-confirmation-evidence"
report = '/tmp/meh-arm64-single-bit-branches-20261021/bench/selfhost/results/arm64-single-bit-branches-2026-10-21'
raise 'confirmation and closing guards incomplete' unless File.file?("#{work}/RUNTIME_CONFIRMED") && File.file?("#{source}/DONE") && File.file?("#{source}/pair-order-check")
raise 'evidence output exists' if File.exist?(evidence)
rows = CSV.read("#{source}/measure/timings.tsv", headers: true, col_sep: "\t")
fixtures = File.readlines("#{source}/fixtures.txt", chomp: true)
raise 'confirmation row inventory mismatch' unless fixtures == ['numeric_arrays'] &&
 rows.map { |row| [row.fetch('fixture'), row.fetch('backend'), Integer(row.fetch('sample'))] }.sort == fixtures.product(%w[baseline-direct darwin-arm64], (1..15).to_a).sort
raise 'unsuccessful confirmation batch' unless rows.all? { |row| row.fetch('status') == '0' && row.fetch('batch_count') == '20' }
summary = CSV.read("#{source}/paired-summary.tsv", headers: true, col_sep: "\t")
raise 'confirmation summary inventory mismatch' unless summary.size == 1 && summary.all? { |row| row.fetch('samples') == '15' && row.fetch('llvm_median_s') == 'unavailable' }
FileUtils.mkdir_p(evidence)
omitted = []
[[source,'runtime-confirmation']].each do |input,label|
Find.find(input) do |file|
 next if file == input || File.symlink?(file)
 if File.directory?(file)
  Find.prune if %w[cache caches].include?(File.basename(file))
  next
 end
 next unless File.file?(file)
 relative = file.delete_prefix("#{input}/")
 if File.basename(file) == 'program'
  omitted << [label+"/"+relative, File.size(file), Digest::SHA256.file(file).hexdigest]
  next
 end
 destination = "#{evidence}/#{label}/#{relative}"
 FileUtils.mkdir_p(File.dirname(destination))
 FileUtils.cp(file, destination)
end
end
raise 'expected two reused images' unless omitted.size==2 && omitted.all?{|r|r[0].start_with?('runtime-confirmation/')}
CSV.open("#{evidence}/omitted-images.tsv", 'w', col_sep: "\t") do |csv|
 csv << %w[file bytes sha256]
 omitted.sort.each { |row| csv << row }
end
[['original-run.sh','run-confirmation.sh','runner.diff'],['original-summary.rb','summarise-confirmation.rb','summary.diff']].each do |before,after,name|
 difference,stderr,status=Open3.capture3('diff','-u',source+'/'+before,source+'/'+after)
 raise 'unexpected private helper diff status' unless status.exitstatus==1 && stderr.empty?
 File.write(evidence+'/'+name,difference)
end
FileUtils.cp("#{work}/RUNTIME_CONFIRMED", evidence)
FileUtils.cp("#{work}/wider/tools.sha256", "#{evidence}/actual-tools.sha256")
%w[confirm-single-bit-runtime.sh prepare-single-bit-runtime-confirmation.rb].each { |name| FileUtils.cp("#{base}/#{name}", evidence) }
FileUtils.cp(__FILE__, evidence)
FileUtils.cp("#{work}/programme-paired-summary.tsv", "#{evidence}/original-three-role-summary.tsv")
File.write("#{evidence}/README", "Only numeric_arrays had a positive runtime interval in the original thirteen-workload cohort. All thirteen actual direct image pairs are byte-identical. This targeted independent confirmation reuses two validated image copies, fifteen alternating pairs, twenty executions per role/sample:30rows/600executions. No compiler ran. Other workload observations and original LLVM references remain separate, with no pooling or discarded samples. Private runner differs only in source-root bindings and direct-only sequence acceptance; selection uses hashed fixture metadata, preserving the original13fixture list. Original/adapted runner/summariser and their diffs are retained. Current measurement revision is recorded only after original ancestry, unchanged compiler/build/performance source, matching worktree status and all five original identity manifests pass; the original compiled-source revision is preserved and the runner revision guard is unchanged. All reused/original image/source/producer/tool/revision closing checks pass. Job RSS is not programme/root/tree/heap memory. Completion does not assert a gain, regression or promotion.\n")
files = Dir.glob("#{evidence}/**/*", File::FNM_DOTMATCH).select { |file| File.file?(file) }.sort
File.write("#{evidence}/SHA256SUMS", files.map { |file| "#{Digest::SHA256.file(file).hexdigest}  #{file.delete_prefix("#{evidence}/")}\n" }.join)
raise 'tar failed' unless system('tar', '-czf', "#{report}/runtime-confirmation-evidence.tar.gz", '-C', evidence, '.')
check = "#{base}/single-bit-runtime-confirmation-archive-check"
raise 'extraction output exists' if File.exist?(check)
FileUtils.mkdir_p(check)
raise 'extract failed' unless system('tar', '-xzf', "#{report}/runtime-confirmation-evidence.tar.gz", '-C', check)
Dir.chdir(check) do
 raise 'manifest differs' unless system('shasum', '-a', '256', '-c', 'SHA256SUMS', out: "#{base}/single-bit-runtime-confirmation-archive-verification.log")
end
FileUtils.cp("#{source}/paired-summary.tsv", "#{report}/runtime-confirmation-summary.tsv")
puts "Archived and verified #{files.size} runtime-confirmation evidence files"
