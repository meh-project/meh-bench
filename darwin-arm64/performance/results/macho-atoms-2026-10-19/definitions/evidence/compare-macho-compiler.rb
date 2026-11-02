require 'csv'
require 'fileutils'
require 'open3'
require 'shellwords'

base, work, root = ARGV
raise 'usage: compare-macho-compiler.rb CAPTURE NEW_WORK ROOT' unless base && work && root && !File.exist?(work)
raise 'missing captured assembly' unless File.file?(File.join(base, 'main.s'))
FileUtils.mkdir_p(work)
def run(argv, log)
	stdout, stderr, status = Open3.capture3(*argv)
	File.write(log, stdout + stderr)
	raise "command failed (#{status.exitstatus}); see #{log}" unless status.success?
	stdout
end
tool = lambda do |name|
	stdout, status = Open3.capture2('sh', File.join(root, 'scripts/llvm-tool.sh'), name)
	raise "missing #{name}" unless status.success?
	stdout.strip
end
size_tool = tool.call('llvm-size')
strip_tool = tool.call('llvm-strip')
mc_line = File.readlines(File.join(base, 'build.log')).select { |line| line.include?('/llvm-mc ') && line.include?('/main.s ') }
raise 'expected one original assembly command' unless mc_line.size == 1
mc = Shellwords.split(mc_line[0])
assembly_index = mc.index { |argument| argument.end_with?('/main.s') }
output_index = mc.index('-o')
raise 'incomplete assembly command' unless assembly_index && output_index
link = File.binread(File.join(base, 'link-arguments.nul')).split("\0")
objects = CSV.read(File.join(base, 'objects.tsv'), headers: true, col_sep: "\t").map { |row| [row['original'], row['captured']] }.to_h
original_main = mc[output_index + 1]
raise 'main object not captured' unless objects.key?(original_main)
assembly = File.read(File.join(base, 'main.s'))
raise 'subsection directive already present' if assembly.include?('.subsections_via_symbols')
raise 'no numbered branch labels found' unless assembly.match?(/\.Lmeh[0-9]+\b/)
local_text_labels = {}
in_text = false
assembly.each_line do |line|
	in_text = line.include?('__TEXT,__text') if line.start_with?('.section ')
	label = /^\s*(\.L[A-Za-z0-9_.$]+):\s*$/.match(line)
	local_text_labels[label[1]] = label[1][1..-1] if in_text && label
end
raise 'missing local text label definitions' if local_text_labels.empty?
summary = [%w[variant status unstripped_bytes stripped_bytes text_bytes section_bytes function_starts].join("\t")]
%w[baseline subsections temporary-branches both].each do |variant|
	dir = File.join(work, variant)
	FileUtils.mkdir(dir)
	image = File.join(dir, 'mehc')
	if variant == 'baseline'
		FileUtils.cp(File.join(base, 'mehc'), image)
	else
		text = assembly
		text = text.gsub(/\.L[A-Za-z0-9_.$]+/) { |label| local_text_labels.fetch(label, label) } if %w[temporary-branches both].include?(variant)
		text = ".subsections_via_symbols\n" + text if %w[subsections both].include?(variant)
		source = File.join(dir, 'main.s'); object = File.join(dir, 'main.o')
		File.write(source, text)
		command = mc.dup
		command[assembly_index] = source; command[output_index + 1] = object
		begin
			run(command, File.join(dir, 'assemble.log'))
		rescue RuntimeError
			raise unless variant == 'subsections' && File.read(File.join(dir, 'assemble.log')).include?('conditional branch requires assembler-local label')
			summary << [variant, 'assembler-rejected', *Array.new(5, 'unavailable')].join("\t")
			puts summary[-1]
			next
		end
		command = link.map { |argument| objects.fetch(argument, argument) }
		command[command.index(objects.fetch(original_main))] = object
		command[command.index('-o') + 1] = image
		command.map! { |argument| argument.start_with?('-Wl,-map,') ? '-Wl,-map,' + File.join(dir, 'link.map') : argument }
		run(command, File.join(dir, 'link.log'))
	end
	run([image, 'check', File.join(root, 'tests/toolchain/fixtures/arm64_reachability_edges.meh'), '--stdlib', File.join(root, 'stdlib')], File.join(dir, 'check.log'))
	sections = run([size_tool, '-A', image], File.join(dir, 'sections.txt'))
	rows = sections.lines.map { |line| match = /^(__\S+)\s+(\d+)\s+\d+/.match(line); match && [match[1], match[2].to_i] }.compact
	starts = run(['xcrun', 'dyld_info', '-function_starts', image], File.join(dir, 'function-starts.txt')).lines.count { |line| line.strip.start_with?('0x') }
	stripped = File.join(dir, 'mehc-stripped')
	run([strip_tool, '-o', stripped, image], File.join(dir, 'strip.log'))
	summary << [variant, 'passed', File.size(image), File.size(stripped), rows.select { |name, _| name == '__text' }.map(&:last).inject(0, :+), rows.map(&:last).inject(0, :+), starts].join("\t")
	puts summary[-1]
end
File.write(File.join(work, 'summary.tsv'), summary.join("\n") + "\n")
File.write(File.join(work, 'DONE'), "baseline, temporary text labels, and combined variants linked and passed compiler reachability check; subsection-only rejected with conditional nonlocal branches; no runtime-speed claim\n")
