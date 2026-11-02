require 'open3'
root = '/tmp/meh-gzip-overlap-flush-20261018'
objdump = ARGV.fetch(0)
object = "#{root}/matchers.o"
symbols, err, status = Open3.capture3(objdump, '-t', object)
abort err unless status.success?
File.write("#{root}/matchers.symbols", symbols)
globals = symbols.lines.map(&:split).select { |row| row[1..3] == ['g', 'F', '__TEXT,__text'] }
%w[baseline overlap].each do |variant|
	name = "_#{variant}MatchLength"
	row = globals.find { |symbol| symbol[4] == name }
	abort "missing #{name}" unless row
	start = row[0].to_i(16)
	finish = globals.map { |symbol| symbol[0].to_i(16) }.select { |address| address > start }.min
	abort 'missing next function' unless finish
	assembly, err, status = Open3.capture3(objdump, '-dr', "--start-address=#{start}", "--stop-address=#{finish}", object)
	abort err unless status.success? && assembly.include?('clz')
	File.write("#{root}/#{variant}-match.disassembly", assembly)
	puts "#{name}: #{finish - start} bytes"
end
