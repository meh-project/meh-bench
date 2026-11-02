#!/usr/bin/env ruby
# Extract the original small test drivers and fixtures before archiving raw data.
require 'csv'
require 'digest'
require 'fileutils'
require 'open3'
require 'rubygems/package'
require 'zlib'

root = File.expand_path(ENV.fetch('MEH_BENCH_ROOT', '..'), __dir__)
records = CSV.read(root + '/selfhost/results/raw-archives.tsv', headers: true, col_sep: "\t")
by_report = Hash.new { |hash, key| hash[key] = [] }

def pax_fields(data)
	fields = {}; offset = 0
	while offset < data.bytesize
		space = data.index(' ', offset)
		raise 'PAX record' unless space
		length = Integer(data.byteslice(offset, space - offset))
		raise 'PAX extent' unless length > space - offset + 2 && offset + length <= data.bytesize
		record = data.byteslice(space + 1, offset + length - space - 1)
		raise 'PAX terminator' unless record.end_with?("\n")
		key, value = record.delete_suffix("\n").split('=', 2)
		raise 'PAX field' unless value
		fields[key] = value
		offset += length
	end
	fields
end

records.each do |row|
	next unless /\.(?:tar\.gz|tgz)\z/.match(row.fetch('path'))
	archive = root + '/' + row.fetch('path').delete_prefix('bench/')
	raise 'archive identity' unless File.size(archive) == Integer(row.fetch('bytes')) && Digest::SHA256.file(archive).hexdigest == row.fetch('sha256')
	report = File.dirname(archive)
	cohort = File.basename(archive).sub(/\.(?:tar\.gz|tgz)\z/, '')
	pending = {}; global = {}; sample = nil
	Zlib::GzipReader.open(archive) do |gz|
		Gem::Package::TarReader.new(gz) do |tar|
			tar.each do |entry|
				kind = entry.header.typeflag
				if kind == 'x' || kind == 'g'
					fields = pax_fields(entry.read)
					kind == 'g' ? global.merge!(fields) : pending.merge!(fields)
					next
				end
				fields = global.merge(pending); pending = {}
				path = (fields['path'] || entry.full_name).delete_prefix('./')
				raise 'unsafe archive path' if path.start_with?('/') || path.split('/').include?('..')
				# Only original top-level drivers/fixtures; omit caches, compiler
				# source trees, generated IR, binaries and native recordings.
				tail = path.sub(/\A\.bench-work\/evidence\/[^\/]+\//, '')
				next unless /\A[^\/]+\.(?:sh|rb|c|awk|pl|meh|patch|json)\z/.match(tail)
				next unless entry.file?
				data = entry.read
				destination = report + '/definitions/' + cohort + '/' + tail
				identity = Digest::SHA256.hexdigest(data)
				if File.exist?(destination)
					raise 'definition collision' unless File.binread(destination) == data
				else
					FileUtils.mkdir_p(File.dirname(destination))
					File.binwrite(destination, data)
				end
				raise 'written definition identity' unless Digest::SHA256.file(destination).hexdigest == identity
				by_report[report] << [File.basename(archive), row.fetch('sha256'), path, destination.delete_prefix(report + '/'), data.bytesize, identity]
				sample ||= [path, identity]
			end
		end
		gz.read(65536) until gz.eof?
	end
	raise 'unconsumed PAX metadata' unless pending.empty?
	# Independently check one selected definition per archive with native tar.
	if sample
		data, error, status = Open3.capture3('tar', '-xOf', archive, './' + sample[0])
		unless status.success?
			data, error, status = Open3.capture3('tar', '-xOf', archive, sample[0])
		end
		raise 'independent definition extraction: ' + error unless status.success? && Digest::SHA256.hexdigest(data) == sample[1]
	end
end
by_report.each do |report, rows|
	CSV.open(report + '/source-definitions.tsv', 'w', col_sep: "\t") do |csv|
		csv << %w[archive archive_sha256 entry definition bytes sha256]
		rows.sort.each { |row| csv << row }
	end
end
puts by_report.values.map(&:size).sum.to_s + ' driver/fixture definitions exported with archive, entry and content identities'
