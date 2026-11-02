require 'fileutils'
root = File.dirname(__FILE__)
abort 'unexpected work directory' unless root == '/tmp/meh-stream-short-copy-20261018'
%w[cache stdlib inputs].each { |name| FileUtils.rm_rf(root + '/' + name) }
removed = []
Dir.glob(root + '/**/*').select { |path| File.file?(path) }.each do |path|
	header = File.open(path, 'rb') { |file| file.read(4) }
	next unless ["\xcf\xfa\xed\xfe".b, "\xfe\xed\xfa\xcf".b, "\x7fELF".b].include?(header)
	FileUtils.rm(path)
	removed << path.sub(root + '/', '')
end
File.write(root + '/cleanup.log', "Removed private caches, stdlib and input copies.\n" + removed.map { |name| "Removed executable #{name}\n" }.join)
puts "removed #{removed.length} private executables; text evidence retained"
