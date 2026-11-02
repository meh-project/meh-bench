require 'rbconfig'
root = File.dirname(__FILE__)
abort 'explicit isolated-window grant required' unless ENV['RAW_OFFSET_TIMING_GRANTED'] == '1'
modes = %w[memory stream coroutine compress]
modes.each do |mode|
	env = {'ROUNDS' => '75', 'RESULT' => 'raw-offset-confirmed-' + mode, 'INPUT_FILTER' => nil}
	log = root + '/raw-offset-confirmed-' + mode + '.log'
	abort 'refusing to overwrite confirmation results: ' + log if File.exist?(log)
	puts 'Starting ' + mode
	STDOUT.flush
	File.open(log, 'w') do |output|
		abort mode + ' measurement failed; see ' + log unless system(env, RbConfig.ruby, root + '/measure.rb', mode, out: output, err: output)
	end
	puts mode + ' timing terminal; guards passed'
	STDOUT.flush
end
puts 'All timing jobs terminal; generating reports'
STDOUT.flush
modes.each do |mode|
	env = {'ROUNDS' => '75', 'RESULT' => 'raw-offset-confirmed-' + mode}
	abort mode + ' report failed' unless system(env, RbConfig.ruby, root + '/report.rb')
end
puts 'All confirmation timing and reports complete'
