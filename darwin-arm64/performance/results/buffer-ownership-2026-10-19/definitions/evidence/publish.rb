require 'fileutils'
require 'digest'
require 'open3'
require 'csv'

root = File.dirname(__FILE__)
repo = '/Users/orb/src/meh'
destination = repo + '/bench/darwin-arm64/performance/results/buffer-ownership-2026-10-19'
stage = root + '/evidence-stage'
FileUtils.mkdir_p(stage)
FileUtils.mkdir_p(destination)

Dir[root + '/**/*'].sort.each do |path|
	relative = path.delete_prefix(root + '/')
	next if relative.match?(%r{\A(?:cache|evidence-stage|fixpoint/cache)/})
	next unless File.file?(path)
	next unless path.match?(/\.(?:meh|rb|sh|log|txt|tsv|sha256|stdout|stderr)\z/)
	next if relative == 'copied-baseline-identities.tsv'
	FileUtils.mkdir_p(File.dirname(stage + '/' + relative))
	FileUtils.cp(path, stage + '/' + relative)
end

sources = %w[mehc/arm64_buffers.meh mehc/arm64_collection_lifetimes.meh tests/memory/run.sh tests/memory/buffer_freeze_ownership.meh]
sources.each do |path|
	target = stage + '/source-snapshot/' + path
	FileUtils.mkdir_p(File.dirname(target))
	FileUtils.cp(repo + '/' + path, target)
end
patch, status = Open3.capture2('git', '-C', repo, 'diff', 'HEAD', '--', *sources)
abort 'could not capture implementation patch' unless status.success?
File.write(stage + '/implementation.patch', patch)
FileUtils.cp('/tmp/meh-stream-table-pointers-20261018/inputs.tsv', stage + '/inputs.tsv')

counts = []
Dir[root + '/*-samples.tsv'].sort.each do |path|
	rows = CSV.read(path, headers: true, col_sep: "\t")
	counts << [File.basename(path), rows.size, rows.map { |row| row['input'] }.uniq.size, rows.map { |row| row['round'] }.uniq.size]
end
File.write(stage + '/sample-counts.tsv', "cohort\tsamples\tinputs\trounds\n" + counts.map { |row| row.join("\t") + "\n" }.join)
Dir[stage + '/*-*.tsv', stage + '/*-config.txt', stage + '/*-sources.sha256'].each do |path|
	FileUtils.cp(path, destination + '/' + File.basename(path))
end
%w[inputs.tsv code-identities.tsv sample-counts.tsv].each { |name| FileUtils.cp(stage + '/' + name, destination + '/' + name) }
out, status = Open3.capture2e('tar', '-czf', destination + '/evidence.tar.gz', '-C', stage, '.')
abort out unless status.success?
manifest = Dir[destination + '/*'].sort.select { |path| File.file?(path) && File.basename(path) != 'SHA256SUMS' }.map do |path|
	Digest::SHA256.file(path).hexdigest + '  ' + File.basename(path) + "\n"
end.join
File.write(destination + '/SHA256SUMS', manifest)
puts destination
puts counts.map { |row| row.join("\t") }
