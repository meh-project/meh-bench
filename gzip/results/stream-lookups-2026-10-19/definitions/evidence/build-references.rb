require 'open3'
require 'fileutils'
root = File.dirname(__FILE__)
repo = '/Users/orb/src/meh'
FileUtils.mkdir_p(root + '/references')
environment = ENV.to_h.reject { |key, value| key.start_with?('MEH', 'BENCH_', 'GO') }
environment['GOTOOLCHAIN'] = 'local'
environment['GOCACHE'] = root + '/references/go-cache'
environment['GOPATH'] = root + '/references/go-path'
versions = []
[['/usr/local/go/bin/go', 'version'], ['/opt/homebrew/opt/llvm/bin/clang++', '--version'], ['/usr/bin/sw_vers'], ['/usr/bin/uname', '-a']].each do |command|
	out, status = Open3.capture2e(environment, *command, unsetenv_others: true)
	abort out unless status.success?
	versions << out
end
File.write(root + '/reference-versions.txt', versions.join("\n"))
%w[compress decompress gunzip_stream].each do |name|
	out, status = Open3.capture2e(environment, '/usr/local/go/bin/go', 'build', '-o', root + '/references/' + name + '-go', './' + name, chdir: repo + '/bench/gzip/compare/go', unsetenv_others: true)
	File.write(root + '/references/' + name + '-go.build.log', out)
	abort out unless status.success?
	out, status = Open3.capture2e(environment, '/opt/homebrew/opt/llvm/bin/clang++', '-O2', '-std=c++26', repo + '/bench/gzip/compare/cpp/' + name + '.cpp', '-lz', '-o', root + '/references/' + name + '-zlib', unsetenv_others: true)
	File.write(root + '/references/' + name + '-zlib.build.log', out)
	abort out unless status.success?
	puts name + ': fresh Go and zlib references built'
	STDOUT.flush
end
