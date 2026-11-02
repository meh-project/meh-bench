require 'fileutils'
require 'digest'
require 'open3'
require 'csv'
root = File.dirname(__FILE__)
repo = '/Users/orb/src/meh'
destination = repo + '/bench/gzip/results/stream-lookups-2026-10-19'
stage = root + '/evidence-stage'
FileUtils.mkdir_p(stage)
FileUtils.mkdir_p(destination)
extensions = /\.(?:meh|rb|sh|log|txt|tsv|sha256|stdout|stderr|asm|go|cpp|mod|sum)\z/
Dir[root + '/**/*'].sort.each do |path|
	relative = path.delete_prefix(root + '/')
	next if relative.match?(%r{\A(?:cache[^/]*|evidence-stage)/|\Areferences/go-(?:cache|path)/})
	next unless File.file?(path) && path.match?(extensions)
	next if relative.start_with?('cached-trial/') && relative.match?(/-(?:samples|paired)\.tsv\z|-(?:sources\.sha256|config\.txt)\z/)
	FileUtils.mkdir_p(File.dirname(stage + '/' + relative))
	FileUtils.cp(path, stage + '/' + relative)
end
sources = ['stdlib/gzip/incremental.meh', 'tests/gzip/stream_tables.meh'] +
	Dir[repo + '/bench/gzip/compare/**/*'].select { |path| File.file?(path) && path.match?(extensions) }.map { |path| path.delete_prefix(repo + '/') }
sources.each do |path|
	target = stage + '/source-snapshot/' + path
	FileUtils.mkdir_p(File.dirname(target))
	FileUtils.cp(repo + '/' + path, target)
end
patch, status = Open3.capture2('git', '-C', repo, 'diff', 'HEAD', '--', 'stdlib/gzip/incremental.meh')
abort 'cannot capture implementation' unless status.success?
File.write(stage + '/implementation.patch', patch)
counts = Dir[root + '/*-samples.tsv'].sort.map do |path|
	rows = CSV.read(path, headers: true, col_sep: "\t")
	key = rows.headers.include?('input') ? 'input' : 'operation'
	[File.basename(path), rows.size, rows.map { |row| row[key] }.uniq.size, rows.map { |row| row['round'] }.uniq.size]
end
File.write(stage + '/sample-counts.tsv', "cohort\tsamples\tinputs_or_operations\trounds\n" + counts.map { |row| row.join("\t") + "\n" }.join)
patterns = %w[*-samples.tsv *-paired.tsv *-summary.tsv *-config.txt *-sources.sha256 inputs.tsv code-identities.tsv reader-code.tsv unchanged-sections.tsv sample-counts.tsv reference-*.txt reference-identities.tsv random-compression-output-identities.tsv]
patterns.flat_map { |pattern| Dir[stage + '/' + pattern] }.uniq.each { |path| FileUtils.cp(path, destination + '/' + File.basename(path)) }
out, status = Open3.capture2e('tar', '-czf', destination + '/evidence.tar.gz', '-C', stage, '.')
abort out unless status.success?
manifest = Dir[destination + '/*'].sort.select { |path| File.file?(path) && File.basename(path) != 'SHA256SUMS' }.map do |path|
	Digest::SHA256.file(path).hexdigest + '  ' + File.basename(path) + "\n"
end.join
File.write(destination + '/SHA256SUMS', manifest)
puts destination
puts counts.map { |row| row.join("\t") }
