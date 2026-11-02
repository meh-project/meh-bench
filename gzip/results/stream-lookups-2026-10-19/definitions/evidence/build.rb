require 'open3'
require 'fileutils'
root = File.dirname(__FILE__)
repo = '/Users/orb/src/meh'
compiler = '/tmp/meh-buffer-freeze-20261018/fixpoint/second'
variant = ARGV.fetch(0)
abort 'invalid variant' unless %w[baseline candidate].include?(variant)
stdlib = root + '/build-stdlib'
expected = File.read(root + '/incremental-' + variant + '.meh')
abort 'wrong build library variant' unless File.read(stdlib + '/gzip/incremental.meh') == expected
environment = ENV.to_h.reject { |key, value| key.start_with?('MEH', 'BENCH_', 'GO') }
environment['MEH_ARM64_PIPELINE'] = 'neon'
environment['MEH_CACHE_DIR'] = root + '/cache'
programs = [
	[repo + '/bench/gzip/compare/meh/gunzip_stream.meh', 'stream/' + (variant == 'baseline' ? 'baseline' : 'production'), []],
	[root + '/coroutine.meh', 'stream/coroutine-' + (variant == 'baseline' ? 'baseline' : 'final'), []]
]
if ENV['FULL'] == '1'
	programs += programs.map { |source, name, flags| [source, name + '-symbols', ['--strip=never']] }
	programs += [
		[repo + '/bench/gzip/compare/meh/decompress.meh', variant == 'baseline' ? 'baseline' : 'production-final', []],
		[repo + '/bench/gzip/compare/meh/compress.meh', 'compress-' + (variant == 'baseline' ? 'baseline' : 'final'), []]
	]
end
programs.each do |source, name, flags|
	args = ['build', source, '--stdlib', stdlib, '--runtime', 'full', '--static-runtime', '--static-stdlib', '-O2', '--force', '-o', root + '/' + name] + flags
	out, status = Open3.capture2e(environment, compiler, *args, unsetenv_others: true)
	File.write(root + '/' + variant + '-current.log', out)
	File.open(root + '/' + variant + '-build.log', 'a') { |file| file.write(out) }
	abort out unless status.success?
	puts 'built ' + name
	STDOUT.flush
end
