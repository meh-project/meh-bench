require 'open3'
root = File.dirname(__FILE__)
repo = '/Users/orb/src/meh'
compiler = root + '/fixpoint/second'
native = %w[buffer_test buffer_freeze_ownership lifetime_edges deinit_methods ownership_transfers collections bytes_dense]
[['native', native], ['llvm', %w[buffer_test buffer_freeze_ownership]]].each do |backend, fixtures|
	fixtures.each do |name|
		environment = ENV.to_h.reject { |key, value| key.start_with?('MEH', 'BENCH_', 'GO') }
		environment['MEH_ARM64_PIPELINE'] = 'neon'
		environment['MEH_CACHE_DIR'] = root + '/cache'
		environment['MEH_LLVM_PREFIX'] = '/opt/homebrew/opt/llvm'
		environment['MEH_BACKEND'] = 'llvm' if backend == 'llvm'
		app = root + '/' + backend + '-' + name
		source = repo + '/tests/memory/' + name + '.meh'
		out, status = Open3.capture2e(environment, '/opt/homebrew/bin/gtimeout', '-k', '5', '240', compiler, 'build', source, '--stdlib', repo + '/stdlib', '--runtime', 'full', '--static-runtime', '--static-stdlib', '-O2', '--force', '-o', app, unsetenv_others: true)
		File.write(app + '.build.log', out)
		abort out unless status.success?
		environment['MEH_LEAK'] = '1'
		environment['MEHPROCS'] = '1'
		out, err, status = Open3.capture3(environment, '/opt/homebrew/bin/gtimeout', '-k', '5', '120', app, unsetenv_others: true)
		File.write(app + '.stdout', out)
		File.write(app + '.stderr', err)
		abort "#{backend} #{name}: #{out} #{err}" unless status.success? && err == "meh leak report: 0 object(s) never freed (0 bytes total)\n"
		puts backend + ': ' + name + ' passed with zero leaks'
		STDOUT.flush
	end
end
