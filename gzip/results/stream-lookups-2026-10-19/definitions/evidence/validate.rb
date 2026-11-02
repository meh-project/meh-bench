require 'open3'
root = File.dirname(__FILE__)
backend = ARGV.fetch(0)
abort 'unsupported backend' unless %w[native llvm].include?(backend)
environment = ENV.to_h.reject { |key, value| key.start_with?('MEH', 'BENCH_', 'GO') }
environment['MEH_ARM64_PIPELINE'] = 'neon'
environment['MEH_CACHE_DIR'] = root + '/cache-validation-' + backend
environment['MEH_LLVM_PREFIX'] = '/opt/homebrew/opt/llvm'
environment['MEH_BACKEND'] = 'llvm' if backend == 'llvm'
[['core', root + '/gzip-core.sh'], ['tar', '/Users/orb/src/meh/tests/gzip/gzip_tar_test.sh']].each do |name, script|
	out, status = Open3.capture2e(environment, '/opt/homebrew/bin/gtimeout', '-k', '5', '600', 'bash', script, root + '/wrapper', unsetenv_others: true)
	File.write(root + '/' + backend + '-' + name + '.log', out)
	abort out unless status.success?
	puts backend + ' ' + name + ' passed'
	STDOUT.flush
end
