require 'open3'
require 'fileutils'
require 'digest'
root = File.dirname(__FILE__)
repo = '/Users/orb/src/meh'
environment = ENV.to_h.reject { |key, _| key.start_with?('MEH', 'BENCH_', 'GO') }
environment['MEH_ARM64_PIPELINE'] = 'neon'
FileUtils.cp('/tmp/meh-stream-table-pointers-20261019/coroutine.meh', root + '/coroutine.meh')
fixtures = {
	'memory' => repo + '/bench/gzip/compare/meh/decompress.meh',
	'stream' => repo + '/bench/gzip/compare/meh/gunzip_stream.meh',
	'coroutine' => root + '/coroutine.meh',
	'compress' => repo + '/bench/gzip/compare/meh/compress.meh'
}
compilers = {
	'baseline' => '/tmp/meh-buffer-freeze-20261018/fixpoint/second',
	'candidate' => root + '/fixpoint/second'
}
abort 'baseline compiler changed' unless Digest::SHA256.file(compilers['baseline']).hexdigest == '26fbc5dda3d24f275f04320b14a5e3b76d8420239afb0916ea5ec60b5cf4eaaa'
paths = Dir[repo + '/{mehc,stdlib}/**/*'].select { |path| File.file?(path) } +
	Dir[root + '/stdlib/**/*'].select { |path| File.file?(path) } + compilers.values + fixtures.values
guards = paths.uniq.sort.to_h { |path| [path, Digest::SHA256.file(path).hexdigest] }
File.write(root + '/build-sources.sha256', guards.map { |path, hash| hash + '  ' + path + "\n" }.join)
identities = []
compilers.each do |variant, compiler|
	environment['MEH_CACHE_DIR'] = root + '/cache-' + variant
	fixtures.each do |name, source|
		FileUtils.mkdir_p(root + '/' + name)
		app = root + '/' + name + '/' + variant
		out, status = Open3.capture2e(environment, '/opt/homebrew/bin/gtimeout', '-k', '5', '180', compiler, 'build', source,
			'--stdlib', root + '/stdlib', '--runtime', 'full', '--static-runtime', '--static-stdlib', '-O2', '--force', '-o', app, unsetenv_others: true)
		File.write(root + '/' + name + '-' + variant + '.build.log', out)
		abort out unless status.success?
		identities << [app, File.size(app), Digest::SHA256.file(app).hexdigest]
		puts name + ' ' + variant + ' built'
		STDOUT.flush
	end
end
guards.each { |path, hash| abort 'build source changed ' + path unless Digest::SHA256.file(path).hexdigest == hash }
File.write(root + '/program-identities.tsv', "program\tbytes\tsha256\n" + identities.map { |row| row.join("\t") + "\n" }.join)
puts 'all builds and source guards passed'
