require 'find'
work, output = ARGV
raise 'usage: archive-evidence.rb WORK NEW_ARCHIVE' unless work && output && !File.exist?(output)
raise 'main evidence queue incomplete' unless File.read(File.join(work, 'evidence-stage')).strip == 'complete'
%w[builders-seven-pairs/DONE profiles/DONE runtime-confirmation/measure/COMPLETE runtime-confirmation/programme-rss/DONE runtime-maps-extended/measure/COMPLETE].each do |name|
	raise "missing completion: #{name}" unless File.file?(File.join(work, name))
end
top_directories = %w[builders-seven-pairs profiles runtime-confirmation runtime-maps-extended binary-audit]
skip_directories = %w[cache caches cache-baseline cache-candidate builders compilers outputs validation-cache-baseline validation-cache-candidate]
files = []
Find.find(work) do |path|
	next if path == work
	relative = path[(work.size + 1)..-1]
	parts = relative.split('/')
	if File.symlink?(path)
		next
	elsif File.directory?(path)
		Find.prune if (parts.size == 1 && !top_directories.include?(parts[0])) || skip_directories.include?(parts[-1])
		next
	end
	next unless File.file?(path)
	if parts.size == 1
		next unless relative =~ /\.(sh|rb|tsv|log|sha256)$/ || relative == 'source-validation-after-evidence' || relative.start_with?('maps-program-validation-')
	end
	next if %w[program mehc baseline-validation-program candidate-validation-program].include?(parts[-1])
	next if relative =~ /\.(o|a|dylib|artifact)$/
	magic = File.open(path, 'rb') { |file| file.read(8) }
	next if magic && (magic.start_with?("\x7fELF".b, "!<arch>\n".b) || ["cffaedfe", "feedfacf", "cafebabe"].include?(magic.unpack('H8')[0]))
	files << relative
end
raise 'empty evidence inventory' if files.empty?
inventory = File.join(work, 'archive-files.txt')
File.write(inventory, files.sort.join("\n") + "\n")
raise 'tar failed' unless system('tar', '-czf', output, '-C', work, '-T', inventory)
puts "archived #{files.size} evidence files; executable images and dependency caches excluded"
