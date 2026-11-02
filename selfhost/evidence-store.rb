#!/usr/bin/env ruby
# Keep benchmark archives outside Git while retaining report-relative access.
require 'csv'
require 'digest'
require 'fileutils'
require 'tempfile'

root = File.expand_path(ENV.fetch('MEH_BENCH_ROOT', '..'), __dir__)
store = File.expand_path(ENV.fetch('MEH_EVIDENCE_STORE', '~/.local/share/meh/benchmark-archives'))
mode = ARGV.shift
abort 'usage: evidence-store.rb collect|restore|verify' unless %w[collect restore verify].include?(mode) && ARGV.empty?
abort 'choose an archive store outside the checkout' if store == root || store.start_with?(root + '/')
manifest = root + '/selfhost/results/raw-archives.tsv'
archive_pattern = /\Abench\/(?:[^\/]+\/)*results\/.+\.(?:tar\.gz|tgz|zip|tar\.xz|tar\.zst)\z/
records = {}
if File.file?(manifest)
	CSV.foreach(manifest, headers: true, col_sep: "\t") do |row|
		path = row.fetch('path')
		raise 'unsafe archive path' unless archive_pattern.match(path) && !path.split('/').include?('..')
		raise 'duplicate archive path' if records.key?(path)
		size = Integer(row.fetch('bytes'))
		hash = row.fetch('sha256')
		raise 'invalid archive identity' unless size >= 0 && /\A[0-9a-f]{64}\z/.match(hash)
		records[path] = [size, hash]
	end
end

def verify(path, identity)
	raise 'missing archive: ' + path unless File.file?(path)
	raise 'archive identity mismatch: ' + path unless [File.size(path), Digest::SHA256.file(path).hexdigest] == identity
end

def link_archive(source, destination)
	return if File.symlink?(source) && File.expand_path(File.readlink(source), File.dirname(source)) == destination
	FileUtils.mkdir_p(File.dirname(source))
	link = source + '.link-' + Process.pid.to_s
	begin
		File.symlink(destination, link)
		File.rename(link, source)
	ensure
		File.unlink(link) if File.symlink?(link)
	end
end

if mode == 'collect'
	paths = Dir.glob(root + '/**/results/**/*.{tar.gz,tgz,zip,tar.xz,tar.zst}').select { |p| File.file?(p) }.uniq
	paths.each do |source|
		path = 'bench/' + source.delete_prefix(root + '/')
		raise 'unsafe archive path' unless archive_pattern.match(path) && !path.split('/').include?('..')
		identity = [File.size(source), Digest::SHA256.file(source).hexdigest]
		raise 'recorded archive changed: ' + path if records.key?(path) && records[path] != identity
		sums = File.dirname(source) + '/SHA256SUMS'
		if File.file?(sums)
			File.foreach(sums) do |line|
				hash, name = line.strip.split(/\s+/, 2)
				next unless name == File.basename(source)
				raise 'report checksum mismatch: ' + path unless hash == identity[1]
			end
		end
		destination = store + '/' + path
		if File.exist?(destination) || File.symlink?(destination)
			verify(destination, identity)
		else
			FileUtils.mkdir_p(File.dirname(destination))
			Tempfile.create('archive-copy-', File.dirname(destination)) do |copy|
				File.open(source, 'rb') { |input| IO.copy_stream(input, copy) }
				copy.flush
				copy.fsync
				verify(copy.path, identity)
				raise 'archive destination appeared: ' + path if File.exist?(destination) || File.symlink?(destination)
				File.rename(copy.path, destination)
			end
		end
		verify(source, identity)
		verify(destination, identity)
		link_archive(source, destination)
		verify(source, identity)
		records[path] = identity
	end
	FileUtils.mkdir_p(File.dirname(manifest))
	Tempfile.create('archive-inventory-', File.dirname(manifest)) do |file|
		csv = CSV.new(file, col_sep: "\t")
		csv << %w[path bytes sha256]
		records.sort.each { |path, identity| csv << [path, *identity] }
		file.flush
		file.fsync
		File.rename(file.path, manifest)
	end
else
	raise 'archive inventory missing' unless File.file?(manifest)
	records.each do |path, identity|
		destination = store + '/' + path
		verify(destination, identity)
		next unless mode == 'restore'
		source = root + '/' + path.delete_prefix('bench/')
		verify(source, identity) if File.exist?(source) || File.symlink?(source)
		link_archive(source, destination)
	end
end
puts mode + ': ' + records.size.to_s + ' archives, ' + records.values.map(&:first).sum.to_s + ' bytes verified'
