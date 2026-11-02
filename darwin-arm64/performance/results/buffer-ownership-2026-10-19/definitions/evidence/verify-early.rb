require 'open3'
root = File.dirname(__FILE__)
repo = '/Users/orb/src/meh'
old = '/tmp/meh-auto-inline-20261018/hygienic/fixpoint/third'
fresh = root + '/fixpoint/first'
environment = ENV.to_h.reject { |key, value| key.start_with?('MEH', 'BENCH_', 'GO') }
environment['MEH_ARM64_PIPELINE'] = 'neon'
environment['MEH_CACHE_DIR'] = root + '/cache'
[
	['old-direct', old, root + '/direct-buffer.meh', '1', false],
	['new-direct', fresh, root + '/direct-buffer.meh', '1', true],
	['new-buffer', fresh, repo + '/tests/memory/buffer_test.meh', 'hello!', true],
	['new-ownership', fresh, repo + '/tests/memory/buffer_freeze_ownership.meh', 'buffer freeze ownership ok', true]
].each do |name, compiler, source, expected, zero|
	app = root + '/' + name
	out, status = Open3.capture2e(environment, compiler, 'build', source, '--stdlib', root + '/baseline-stdlib', '--runtime', 'full', '--static-runtime', '--static-stdlib', '-O2', '--force', '-o', app, unsetenv_others: true)
	File.write(app + '.build.log', out)
	abort out unless status.success?
	out, err, status = Open3.capture3(environment.merge('MEH_LEAK' => '1', 'MEHPROCS' => '1'), app, unsetenv_others: true)
	File.write(app + '.stdout', out)
	File.write(app + '.stderr', err)
	abort "#{name}: #{out} #{err}" unless status.success? && out == expected + "\n" && (!zero || err == "meh leak report: 0 object(s) never freed (0 bytes total)\n")
	puts name + ': ' + err
	STDOUT.flush
end
