require 'open3'
root = File.dirname(__FILE__)
repo = '/Users/orb/src/meh'
compiler = root + '/fixpoint/second'
environment = ENV.to_h.reject { |key, _| key.start_with?('MEH', 'BENCH_', 'GO') }
environment['MEH_ARM64_PIPELINE'] = 'neon'
environment['MEH_LLVM_PREFIX'] = '/opt/homebrew/opt/llvm'
tests = %w[darwin_arm64_raw_volatile_test.sh darwin_arm64_raw_generic_scalar_test.sh darwin_arm64_scalar_helper_inline_test.sh]
tests.each do |name|
	out, status = Open3.capture2e(environment, '/opt/homebrew/bin/gtimeout', '-k', '5', '600', 'bash', repo + '/tests/toolchain/' + name, compiler, repo + '/stdlib', unsetenv_others:true)
	File.write(root + '/' + name + '.log', out)
	abort out unless status.success?
	puts name + ' passed'
	STDOUT.flush
end
%w[native llvm].each do |backend|
	environment['MEH_CACHE_DIR'] = root + '/cache-validation-' + backend
	environment['MEH_BACKEND'] = backend == 'llvm' ? 'llvm' : ''
	%w[gzip_differential_test.sh gzip_tar_test.sh].each do |name|
		out, status = Open3.capture2e(environment, '/opt/homebrew/bin/gtimeout', '-k', '5', '900', 'bash', repo + '/tests/gzip/' + name, root + '/wrapper', unsetenv_others:true)
		File.write(root + '/' + backend + '-' + name + '.log', out)
		abort out unless status.success?
		puts backend + ' ' + name + ' passed'
		STDOUT.flush
	end
end
