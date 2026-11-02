require 'open3'
root = File.dirname(__FILE__)
environment = ENV.to_h.reject { |key, value| key.start_with?('MEH', 'BENCH_', 'GO') }
environment['MEH_ARM64_PIPELINE'] = 'neon'
environment['MEH_CACHE_DIR'] = root + '/cache'
%w[repeat repeat-co].each do |fixture|
	[['baseline', '/tmp/meh-auto-inline-20261018/hygienic/fixpoint/third'], ['candidate', root + '/fixpoint/second']].each do |name, compiler|
		app = root + '/' + fixture + '-' + name
		out, status = Open3.capture2e(environment, compiler, 'build', root + '/' + fixture + '.meh', '--stdlib', root + '/baseline-stdlib', '--runtime', 'full', '--static-runtime', '--static-stdlib', '-O2', '--force', '-o', app, unsetenv_others: true)
		File.write(app + '.build.log', out)
		abort out unless status.success?
		puts 'built ' + fixture + '-' + name
		STDOUT.flush
	end
end
