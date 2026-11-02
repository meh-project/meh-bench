require 'fileutils'
require 'open3'
require 'digest'
require 'csv'
root = File.dirname(__FILE__)
repo = '/Users/orb/src/meh'
previous = '/tmp/meh-stream-table-pointers-20261019'
abort 'already prepared' if File.exist?(root + '/build-stdlib')
%w[stream coroutine memory inputs base-tree].each { |name| FileUtils.mkdir_p(root + '/' + name) }
archive, status = Open3.capture2('git', '-C', repo, 'archive', 'd8b4fecc', 'stdlib')
abort 'git archive failed' unless status.success?
File.binwrite(root + '/baseline-stdlib.tar', archive)
out, status = Open3.capture2e('tar', '-xf', root + '/baseline-stdlib.tar', '-C', root + '/base-tree')
abort out unless status.success?
FileUtils.mv(root + '/base-tree/stdlib', root + '/baseline-stdlib')
FileUtils.rm_rf(root + '/base-tree')
FileUtils.rm_f(root + '/baseline-stdlib.tar')
FileUtils.cp(previous + '/coroutine.meh', root + '/coroutine.meh')
FileUtils.cp(previous + '/report.rb', root + '/report.rb')
rows = CSV.read(previous + '/inputs.tsv', headers: true, col_sep: "\t").select do |row|
	%w[mixed.input random.input source.input text.input].include?(File.basename(row['input'])) || File.basename(row['input']).start_with?('periodic-')
end
CSV.open(root + '/inputs.tsv', 'w', col_sep: "\t") do |file|
	file << %w[input gzip bytes sha256 gzip_sha256]
	rows.each_with_index do |row, index|
		target = root + '/inputs/' + index.to_s + '.gz'
		FileUtils.cp(row['gzip'], target)
		file << [row['input'], target, row['bytes'], row['sha256'], row['gzip_sha256']]
	end
end
old_compiler = '/tmp/meh-auto-inline-20261018/hygienic/fixpoint/third'
new_compiler = '/tmp/meh-buffer-freeze-20261018/fixpoint/second'
abort 'old compiler changed' unless Digest::SHA256.file(old_compiler).hexdigest == '6776fa11db8e33a5e05f6e7110850ac35553182cbd7558b8c0afa9e20196267a'
abort 'new compiler changed' unless Digest::SHA256.file(new_compiler).hexdigest == '26fbc5dda3d24f275f04320b14a5e3b76d8420239afb0916ea5ec60b5cf4eaaa'
File.write(root + '/build-config.txt', "baseline=d8b4fecc\ncandidate=43671991\nbaseline_compiler=#{old_compiler}\ncandidate_compiler=#{new_compiler}\npipeline=neon\nflags=-O2 --runtime full --static-runtime --static-stdlib --force\n")
fixtures = {
	'stream' => repo + '/bench/gzip/compare/meh/gunzip_stream.meh',
	'coroutine' => root + '/coroutine.meh',
	'memory' => repo + '/bench/gzip/compare/meh/decompress.meh'
}
[['baseline', old_compiler, root + '/baseline-stdlib'], ['candidate', new_compiler, repo + '/stdlib']].each do |variant, compiler, library|
	FileUtils.rm_rf(root + '/build-stdlib')
	FileUtils.cp_r(library, root + '/build-stdlib')
	paths = Dir[root + '/build-stdlib/**/*'].select { |path| File.file?(path) }.sort
	guard = paths.to_h { |path| [path, Digest::SHA256.file(path).hexdigest] }
	File.write(root + '/' + variant + '-library-sources.sha256', guard.map { |path, hash| hash + '  ' + path + "\n" }.join)
	environment = ENV.to_h.reject { |key, value| key.start_with?('MEH', 'BENCH_', 'GO') }
	environment['MEH_ARM64_PIPELINE'] = 'neon'
	environment['MEH_CACHE_DIR'] = root + '/cache-' + variant
	fixtures.each do |name, source|
		app = root + '/' + name + '/' + variant
		out, status = Open3.capture2e(environment, '/opt/homebrew/bin/gtimeout', '-k', '5', '300', compiler, 'build', source, '--stdlib', root + '/build-stdlib', '--runtime', 'full', '--static-runtime', '--static-stdlib', '-O2', '--force', '-o', app, unsetenv_others: true)
		File.write(root + '/' + variant + '-' + name + '.build.log', out)
		abort out unless status.success?
		puts variant + ' ' + name + ' built'
		STDOUT.flush
	end
	guard.each { |path, hash| abort 'library changed during build' unless Digest::SHA256.file(path).hexdigest == hash }
end
programs = fixtures.keys.flat_map { |name| %w[baseline candidate].map { |variant| root + '/' + name + '/' + variant } }
File.write(root + '/program-identities.tsv', "program\tbytes\tsha256\n" + programs.map { |path| [path, File.size(path), Digest::SHA256.file(path).hexdigest].join("\t") + "\n" }.join)
puts 'all builds and library guards passed'
