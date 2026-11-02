require 'open3'
root = File.dirname(__FILE__)
repo = '/Users/orb/src/meh'
compiler = ENV.fetch('COMPILER', '/tmp/meh-buffer-freeze-20261018/fixpoint/second')
source = repo + '/tests/gzip/stream_tables.meh'
co = File.read(source).sub('fn main()', 'fn runChecks()') + "\nfn main() { task = co runChecks(); wait(task) }\n"
File.write(root + '/tables-coroutine.meh', co)
modes = %w[baseline-native native llvm native-co]
modes = modes.drop(1) if ENV['SKIP_BASELINE'] == '1'
modes = modes.take(2) if ENV['FAST'] == '1'
modes.each do |mode|
	environment = ENV.to_h.reject { |key, value| key.start_with?('MEH', 'BENCH_', 'GO') }
	environment['MEH_ARM64_PIPELINE'] = 'neon'
	environment['MEH_CACHE_DIR'] = root + '/cache-tables'
	environment['MEH_LLVM_PREFIX'] = '/opt/homebrew/opt/llvm'
	environment['MEH_BACKEND'] = 'llvm' if mode == 'llvm'
	stdlib = mode.start_with?('baseline') ? root + '/baseline-stdlib' : repo + '/stdlib'
	app = root + '/tables-' + mode
	input = mode == 'native-co' ? root + '/tables-coroutine.meh' : source
	args = ['-k', '5', '240', compiler, 'build', input, '--stdlib', stdlib, '--runtime', 'full', '--static-runtime', '--static-stdlib', '-O2', '--force', '-o', app]
	out, status = Open3.capture2e(environment, '/opt/homebrew/bin/gtimeout', *args, unsetenv_others: true)
	File.write(root + '/tables-' + mode + '.build.log', out)
	abort out unless status.success?
	environment['MEH_LEAK'] = '1'
	environment['MEHPROCS'] = '1'
	out, err, status = Open3.capture3(environment, '/opt/homebrew/bin/gtimeout', '-k', '5', '180', app, unsetenv_others: true)
	File.write(root + '/tables-' + mode + '.stdout', out)
	File.write(root + '/tables-' + mode + '.stderr', err)
	abort "#{mode}: #{out} #{err}" unless status.success? && out == "stream tables: 1740 endpoint cases and 4 reserved codes passed\n" && err == "meh leak report: 0 object(s) never freed (0 bytes total)\n"
	puts mode + ': table endpoints, reserved codes and zero leaks passed'
	STDOUT.flush
end
