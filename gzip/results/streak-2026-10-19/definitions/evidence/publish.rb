require 'fileutils'
require 'digest'
require 'open3'
require 'csv'

root = File.dirname(__FILE__)
repo = '/Users/orb/src/meh'
destination = repo + '/bench/gzip/results/streak-2026-10-19'
stage = root + '/evidence-stage'
FileUtils.rm_rf(stage)
FileUtils.mkdir_p(stage)
FileUtils.mkdir_p(destination)
extensions = /\.(?:meh|rb|log|txt|tsv|sha256)\z/
Dir[root + '/**/*'].sort.each do |path|
	relative = path.delete_prefix(root + '/')
	next if relative.match?(%r{\A(?:cache[^/]*|evidence-stage)/})
	next unless File.file?(path) && (path.match?(extensions) || relative.match?(%r{\A(?:baseline-stdlib|build-stdlib)/}))
	FileUtils.mkdir_p(File.dirname(stage + '/' + relative))
	FileUtils.cp(path, stage + '/' + relative)
end
%w[decompress.meh gunzip_stream.meh].each do |name|
	FileUtils.mkdir_p(stage + '/fixtures')
	FileUtils.cp(repo + '/bench/gzip/compare/meh/' + name, stage + '/fixtures/' + name)
end
counts = %w[memory stream coroutine].map do |fixture|
	name = fixture + '-confirmed-samples.tsv'
	rows = CSV.read(root + '/' + name, headers: true, col_sep: "\t")
	groups = rows.group_by { |row| [row['input'], row['round']] }
	abort 'incomplete cohort' unless rows.size == 1800 && groups.size == 600 &&
		groups.values.all? { |group| group.map { |row| row['variant'] }.sort == %w[baseline candidate control] } &&
		rows.all? { |row| row['ns'].to_i > 0 && row['rss_bytes'].to_i > 0 } &&
		rows.map { |row| row['round'].to_i }.uniq.sort == (0...75).to_a
	[name, rows.size, rows.map { |row| row['input'] }.uniq.size, 75]
end
File.write(stage + '/sample-counts.tsv', "cohort\tsamples\tinputs\trounds\n" + counts.map { |row| row.join("\t") + "\n" }.join)
%w[*-samples.tsv *-paired.tsv *-config.txt *-sources.sha256 inputs.tsv program-identities.tsv sample-counts.tsv].flat_map do |pattern|
	Dir[stage + '/' + pattern]
end.uniq.each { |path| FileUtils.cp(path, destination + '/' + File.basename(path)) }
out, status = Open3.capture2e('tar', '-czf', destination + '/evidence.tar.gz', '-C', stage, '.')
abort out unless status.success?
puts counts.map { |row| row.join("\t") }
