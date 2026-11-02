require 'csv'
require 'digest'
require 'fileutils'
require 'find'
require 'open3'
base = '/tmp/meh-arm64-resume-20261020/bloat-review'
work = "#{base}/zero-branches"
source = "#{work}/runtime-confirmation"
evidence = "#{base}/zero-runtime-confirmation-evidence"
report = '/tmp/meh-arm64-zero-branches-20261020/bench/selfhost/results/arm64-zero-branches-2026-10-20'
raise 'confirmation and closing guards incomplete' unless File.file?("#{work}/RUNTIME_CONFIRMED") && File.file?("#{source}/DONE") && File.file?("#{source}/pair-order-check")
raise 'evidence output exists' if File.exist?(evidence)
rows = CSV.read("#{source}/measure/timings.tsv", headers: true, col_sep: "\t")
fixtures = File.readlines("#{source}/fixtures.txt", chomp: true)
raise 'confirmation row inventory mismatch' unless fixtures.size == 13 && fixtures.uniq.size == 13 &&
 rows.map { |row| [row.fetch('fixture'), row.fetch('backend'), Integer(row.fetch('sample'))] }.sort == fixtures.product(%w[baseline-direct darwin-arm64], (1..15).to_a).sort
raise 'unsuccessful confirmation batch' unless rows.all? { |row| row.fetch('status') == '0' && row.fetch('batch_count') == '20' }
summary = CSV.read("#{source}/paired-summary.tsv", headers: true, col_sep: "\t")
raise 'confirmation summary inventory mismatch' unless summary.size == 13 && summary.all? { |row| row.fetch('samples') == '15' && row.fetch('llvm_median_s') == 'unavailable' }
FileUtils.mkdir_p(evidence)
omitted = []
failed = work + '/runtime-confirmation-before-revision-refresh'
raise 'missing untimed failure evidence' unless File.file?(failed+'/failure.txt') && !File.exist?(failed+'/measure')
[[source,'runtime-confirmation'],[failed,'runtime-confirmation-before-revision-refresh']].each do |input,label|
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
raise 'expected26images per current/failed cohort' unless omitted.size==52 && omitted.count{|r|r[0].start_with?('runtime-confirmation/')}==26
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
FileUtils.cp("#{work}/wider-v3/tools.sha256", "#{evidence}/actual-tools.sha256")
%w[confirm-zero-runtime.sh prepare-zero-runtime-confirmation.rb].each { |name| FileUtils.cp("#{base}/#{name}", evidence) }
FileUtils.cp(__FILE__, evidence)
FileUtils.cp("#{work}/programme-paired-summary.tsv", "#{evidence}/original-three-role-summary.tsv")
File.write("#{evidence}/README", "Fifteen alternating direct pairs for every original workload, twenty executions per batch. The26images are byte-identical copies from the completed original three-role cohort and were warmed/validated before timing; no compilers ran. Original three-role/LLVM references remain separate. Private runner differs only in fixedroot bindings and direct-only sequence acceptance; original/adapted helpers and diffs are retained. All390batchrows/7800executions and closing identity checks pass. No workload omitted or ordinary sample discarded. Job RSS is not programme/heap memory. A completion marker is not performance acceptance. The separately retained first attempt failed its unchanged revision guard before any timed samples; it is not counted. The retry retains the original source revision and records the current measurement revision only after ancestry, unchanged compiler/build/fixture source, matching working-tree inventory and all original content/producer/programme manifest checks. Both revision records and their policy are hashed.\n")
files = Dir.glob("#{evidence}/**/*", File::FNM_DOTMATCH).select { |file| File.file?(file) }.sort
File.write("#{evidence}/SHA256SUMS", files.map { |file| "#{Digest::SHA256.file(file).hexdigest}  #{file.delete_prefix("#{evidence}/")}\n" }.join)
raise 'tar failed' unless system('tar', '-czf', "#{report}/runtime-confirmation-evidence.tar.gz", '-C', evidence, '.')
check = "#{base}/zero-runtime-confirmation-archive-check"
raise 'extraction output exists' if File.exist?(check)
FileUtils.mkdir_p(check)
raise 'extract failed' unless system('tar', '-xzf', "#{report}/runtime-confirmation-evidence.tar.gz", '-C', check)
Dir.chdir(check) do
 raise 'manifest differs' unless system('shasum', '-a', '256', '-c', 'SHA256SUMS', out: "#{base}/zero-runtime-confirmation-archive-verification.log")
end
FileUtils.cp("#{source}/paired-summary.tsv", "#{report}/runtime-confirmation-summary.tsv")
puts "Archived and verified #{files.size} runtime-confirmation evidence files"
