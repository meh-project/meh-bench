require 'open3'
root = File.dirname(__FILE__)
repo = '/Users/orb/src/meh'
environment = ENV.to_h.reject { |key, value| key.start_with?('MEH', 'BENCH_', 'GO') }
environment['MEH_ARM64_PIPELINE'] = 'neon'
environment['MEH_CACHE_DIR'] = root + '/cache'
[
	['old-ownership', '/tmp/meh-auto-inline-20261018/hygienic/fixpoint/third', 'buffer_freeze_ownership'],
	['freeze-only-buffer', root + '/freeze-only-compiler', 'buffer_test']
].each do |name, compiler, fixture|
	app = root + '/' + name
	out, status = Open3.capture2e(environment, compiler, 'build', repo + '/tests/memory/' + fixture + '.meh', '--stdlib', repo + '/stdlib', '--runtime', 'full', '--static-runtime', '--static-stdlib', '-O2', '--force', '-o', app, unsetenv_others: true)
	File.write(app + '.build.log', out)
	abort out unless status.success?
	out, err, status = Open3.capture3(environment.merge('MEH_LEAK' => '1', 'MEHPROCS' => '1'), app, unsetenv_others: true)
	File.write(app + '.stdout', out)
	File.write(app + '.stderr', err)
	abort name + ': ' + out + err unless status.success? && err.match?(/meh leak report: [1-9]\d* object\(s\) never freed/)
	puts name + ': expected old leak reproduced'
end
