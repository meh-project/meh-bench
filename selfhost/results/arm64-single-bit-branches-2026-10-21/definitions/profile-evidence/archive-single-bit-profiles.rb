require 'csv'
require 'digest'
require 'fileutils'
require 'find'
base = '/tmp/meh-arm64-resume-20261020/bloat-review'
work = base + '/single-bit-branches'
source = work + '/profiles'
report = '/tmp/meh-arm64-single-bit-branches-20261021/bench/selfhost/results/arm64-single-bit-branches-2026-10-21'
evidence = base + '/single-bit-profile-evidence'
raise 'profile incomplete' unless File.file?(source + '/DONE')
raise 'output exists' if File.exist?(evidence)
rows = CSV.read(source + '/summary.tsv', headers: true, col_sep: "\t")
raise 'profile inventory differs' unless rows.map { |r| r['builder'] } == %w[baseline candidate]
rows.each do |row|
	raise 'invalid RSS coverage' unless Integer(row['samples']) > 0 && Integer(row['sampled_compiler_peak_rss_bytes']) > 0 && Integer(row['sampled_tree_peak_rss_bytes']) >= Integer(row['sampled_compiler_peak_rss_bytes'])
end
FileUtils.mkdir_p(evidence)
omitted = []
Find.find(source) do |file|
	next if File.symlink?(file)
	if File.directory?(file)
		Find.prune if File.basename(file) == 'cache'
		next
	end
	next unless File.file?(file)
	relative = file.delete_prefix(source + '/')
	if File.basename(file) == 'mehc' || relative.start_with?('builders/')
		omitted << [relative, File.size(file), Digest::SHA256.file(file).hexdigest]
		next
	end
	target = evidence + '/profiles/' + relative
	FileUtils.mkdir_p(File.dirname(target))
	FileUtils.cp(file, target)
end
raise 'expected2builders+2generated+activeimage' unless omitted.size == 5
CSV.open(evidence + '/omitted-images.tsv', 'w', col_sep: "\t") do |csv|
	csv << %w[file bytes sha256]
	omitted.sort.each { |row| csv << row }
end
FileUtils.cp(base + '/profile-single-bit-branches.sh', evidence)
FileUtils.cp(__FILE__, evidence)
FileUtils.cp('/tmp/meh-arm64-resume-20261019/llvm-memory-probe/process-memory.awk', evidence)
FileUtils.cp('/tmp/meh-arm64-resume-20261019/llvm-memory-probe/observer-test.sh', evidence)
FileUtils.cp('/Users/orb/src/meh/bench/selfhost/phase-summary.awk', evidence)
File.write(evidence + '/README', "Separate diagnostic baseline/candidate compiler builds with phase tracing and process subtree RSS sampling, not throughput samples. All observer and generated-programme checks and closing source/tool/producer/revision guards pass. Output identities are retained separately; no cross-path content equality assertion. Shared pages may be counted repeatedly and samples can miss peaks. BSD job peak may belong to descendants. Heap bytes and allocation byte volume unavailable. Raw samples, process trees, traces, sections, tools, policy and all guard results retained.\n")
files = Dir.glob(evidence + '/**/*', File::FNM_DOTMATCH).select { |file| File.file?(file) }.sort
File.write(evidence + '/SHA256SUMS', files.map { |file| "#{Digest::SHA256.file(file).hexdigest}  #{file.delete_prefix(evidence + '/')}\n" }.join)
raise 'archive failed' unless system('tar', '-czf', report + '/profile-evidence.tar.gz', '-C', evidence, '.')
check = base + '/single-bit-profile-archive-check'
raise 'check output exists' if File.exist?(check)
FileUtils.mkdir_p(check)
raise 'extract failed' unless system('tar', '-xzf', report + '/profile-evidence.tar.gz', '-C', check)
Dir.chdir(check) do
	raise 'archive verification failed' unless system('shasum', '-a', '256', '-c', 'SHA256SUMS', out: base + '/single-bit-profile-archive-verification.log')
end
FileUtils.cp(source + '/summary.tsv', report + '/profile-summary.tsv')
File.open(report + '/profile-phases.txt', 'w') do |file|
	%w[baseline candidate].each do |builder|
		file.puts builder
		file.write(File.read(source + '/' + builder + '/phases.txt'))
	end
end
puts "Archived and verified #{files.size} separate profiling evidence files."
