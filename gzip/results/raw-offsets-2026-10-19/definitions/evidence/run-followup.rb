require 'rbconfig'
require 'csv'
root = File.dirname(__FILE__)
abort 'explicit isolated-window grant required' unless ENV['RAW_OFFSET_TIMING_GRANTED'] == '1'
selected = {
	'memory' => %w[random.input],
	'stream' => %w[fields.c grammar.lsp xargs.1],
	'compress' => %w[random.input text.input fields.c sum xargs.1 periodic-1.input periodic-7.input]
}
inputs = CSV.read(root + '/inputs.tsv', headers: true, col_sep: "\t")
selected.each do |mode, names|
	paths = inputs.map { |row| row['input'] }.select { |path| names.include?(File.basename(path)) }
	abort 'ambiguous/missing selection for ' + mode unless paths.length == names.length && paths.map { |path| File.basename(path) }.sort == names.sort
	filter = '\\A(?:' + paths.map { |path| Regexp.escape(path) }.join('|') + ')\\z'
	env = {'ROUNDS' => '375', 'RESULT' => 'raw-offset-followup-' + mode, 'INPUT_FILTER' => filter}
	log = root + '/raw-offset-followup-' + mode + '.log'
	abort 'refusing to overwrite follow-up results: ' + log if File.exist?(log)
	puts 'Starting ' + mode + ': ' + paths.join(', ')
	STDOUT.flush
	File.open(log, 'w') do |output|
		abort mode + ' measurement failed; see ' + log unless system(env, RbConfig.ruby, root + '/measure.rb', mode, out: output, err: output)
	end
	puts mode + ' follow-up timing terminal; guards passed'
	STDOUT.flush
end
puts 'All follow-up timing jobs terminal; generating reports'
STDOUT.flush
selected.each_key do |mode|
	env = {'ROUNDS' => '375', 'RESULT' => 'raw-offset-followup-' + mode}
	abort mode + ' report failed' unless system(env, RbConfig.ruby, root + '/report.rb')
end
puts 'All follow-up timing and reports complete'
