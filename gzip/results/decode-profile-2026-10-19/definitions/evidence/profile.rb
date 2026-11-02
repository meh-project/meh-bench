require 'open3'
root = File.dirname(__FILE__)
[['mixed', '7999998'], ['random', '8000000'], ['text', '8000000']].each do |name, count|
	output = File.open(root + '/' + name + '.stdout', 'w')
	errors = File.open(root + '/' + name + '.stderr', 'w')
	pid = Process.spawn(root + '/stream', root + '/' + name + '.input.gz', count, out: output, err: errors)
	message, status = Open3.capture2e('/usr/bin/sample', pid.to_s, '3', '1', '-file', root + '/' + name + '.sample.txt')
	File.write(root + '/' + name + '.sample.log', message)
	abort message unless status.success?
	_, result = Process.wait2(pid)
	output.close
	errors.close
	abort name + ' fixture failed' unless result.success? && File.read(root + '/' + name + '.stdout') == "complete\n"
	puts name + ' sampling and complete-decode guards passed'
	STDOUT.flush
end
