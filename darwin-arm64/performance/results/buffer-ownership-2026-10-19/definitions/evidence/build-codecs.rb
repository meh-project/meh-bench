require 'open3'
root = File.dirname(__FILE__)
repo = '/Users/orb/src/meh'
environment = ENV.to_h.reject { |key, value| key.start_with?('MEH', 'BENCH_', 'GO') }
environment['MEH_ARM64_PIPELINE'] = 'neon'
environment['MEH_CACHE_DIR'] = root + '/cache'
baseline = ENV['BASELINE'] == '1'
compiler = baseline ? '/tmp/meh-auto-inline-20261018/hygienic/fixpoint/third' : root + '/fixpoint/second'
[
	[repo + '/bench/gzip/compare/meh/gunzip_stream.meh', 'stream-candidate'],
	[root + '/coroutine.meh', 'coroutine-candidate'],
	[repo + '/bench/gzip/compare/meh/decompress.meh', 'memory-candidate'],
	[repo + '/bench/gzip/compare/meh/compress.meh', 'compress-final']
].each do |source, name|
	name = name.sub(/candidate|final/, 'baseline') if baseline
	out, status = Open3.capture2e(environment, compiler, 'build', source, '--stdlib', root + '/baseline-stdlib', '--runtime', 'full', '--static-runtime', '--static-stdlib', '-O2', '--force', '-o', root + '/' + name, unsetenv_others: true)
	File.write(root + '/' + name + '.build.log', out)
	abort out unless status.success?
	puts 'built ' + name
	STDOUT.flush
end
