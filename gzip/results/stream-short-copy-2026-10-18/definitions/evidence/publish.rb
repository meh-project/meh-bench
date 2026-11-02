require 'fileutils'
require 'digest'
require 'open3'
require 'csv'
root = File.dirname(__FILE__)
repo = '/Users/orb/src/meh'
dest = repo + '/bench/gzip/results/stream-short-copy-2026-10-18'
paths = %w[stdlib/gzip/incremental.meh tests/gzip/codec_regressions.meh tests/gzip/gzip_differential_test.sh tests/gzip/stream_short_copy.meh tests/gzip/stream_short_copy_test.sh tests/gzip/stream_window_guard.c bench/gzip/compare/meh/gunzip_stream.meh]
paths.each { |path| FileUtils.cp(repo + '/' + path, root + '/' + File.basename(path)) }
patch, err, status = Open3.capture3('git', 'diff', '--', *paths, :chdir => repo)
abort err unless status.success?
File.write(root + '/source.patch', patch)
counts = Dir.glob(root + '/**/*samples.tsv').sort.map do |path|
	rows = CSV.read(path, headers: true, col_sep: "\t")
	[path.sub(root + '/', ''), rows.length, rows.map { |row| row['input'] }.uniq.length * 6]
end
File.write(root + '/sample-counts.tsv', "cohort\ttimed_executions\twarmup_executions\n" + counts.map { |row| row.join("\t") + "\n" }.join + "TOTAL\t#{counts.map { |row| row[1] }.inject(0, :+)}\t#{counts.map { |row| row[2] }.inject(0, :+)}\n")
File.write(root + '/experiment-notes.txt', <<~TEXT)
  Baseline is 990858b9; compiler and runtime are unchanged.
  Final ordinary executable is stream/production, coroutine executable is stream/coroutine-final.
  Final source is incremental.meh and matches incremental-final.meh.
  Final pilot and confirmed executable hashes must match code-identities.tsv.
  All final native/LLVM core differential and streaming/tar suites pass.
  Three final guarded modes pass, as do coroutine reader/emitter metadata and error-state models.
  Exact coroutine comparisons pass on all 22 original byte sequences, with zero leaks.
  Initial short-only, general-helper-through-emitter, packed and direct-match-only variants are rejected, not retained.
  Packed-locals was built but not timed; base-trial restores the ordinary emitter frame but still regresses.
  invalid-stale-build files are deliberately marked .invalid and excluded from all counts and results.
  The failed reserved-name build is preserved as packed-reserved-name.log.
  The intermediate direct correctness run was interrupted before final source/model validation; final logs supersede it.
  Source/input/executable/compiler guards pass in every valid timing cohort.
  No builds, profiles or reporting overlap timings.
  Input data, caches, compiler and executable binaries are excluded from the evidence archive.
  Sample counts exclude warmups, which are listed separately; .invalid files are excluded from both.
TEXT
Dir.glob(root + '/{final,coroutine-final}-{confirmed,extended}-*-paired.tsv').each { |path| FileUtils.cp(path, dest) }
%w[code-identities.tsv unchanged-sections.tsv sample-counts.tsv inputs.tsv].each { |name| FileUtils.cp(root + '/' + name, dest) }
files = Dir.glob(root + '/**/*').select do |path|
	rel = path.sub(root + '/', '')
	File.file?(path) && !rel.match(/\A(?:cache|stdlib|inputs)\//) &&
		(File.extname(path).match(/\A\.(?:rb|sh|meh|c|tsv|log|txt|sha256|stdout|stderr|disassembly|patch|invalid)\z/) || rel == 'wrapper')
end.map { |path| path.sub(root + '/', '') }.sort
out, err, status = Open3.capture3('tar', '-czf', dest + '/evidence.tar.gz', '-C', root, *files)
abort out + err unless status.success?
files = Dir.children(dest).reject { |name| name == 'SHA256SUMS' }.sort
File.write(dest + '/SHA256SUMS', files.map { |name| Digest::SHA256.file(dest + '/' + name).hexdigest + '  ' + name + "\n" }.join)
puts "#{files.length} published files, #{counts.map { |row| row[1] }.inject(0, :+)} valid timed executions"
