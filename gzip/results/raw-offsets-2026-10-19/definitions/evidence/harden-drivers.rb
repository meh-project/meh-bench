root = File.dirname(__FILE__)
path = root + '/measure.rb'
source = File.read(path)
source = source.sub("inputs = inputs.select { |row| row['input'].match?(Regexp.new(ENV['INPUT_FILTER'])) } if ENV['INPUT_FILTER']\n", "inputs = inputs.select { |row| row['input'].match?(Regexp.new(ENV['INPUT_FILTER'])) } if ENV['INPUT_FILTER']\nabort 'no matching inputs' if inputs.empty?\nabort 'rounds must be positive' unless rounds > 0\n")
needle = "guards = paths.uniq.sort.to_h { |path| [path, Digest::SHA256.file(path).hexdigest] }\n"
insert = <<~'CODE'
build_manifest = root + '/build-sources.sha256'
program_manifest = root + '/program-identities.tsv'
saved_build = File.readlines(build_manifest, chomp: true).to_h do |line|
	hash, path = line.split('  ', 2)
	abort 'invalid build manifest' unless hash&.match?(/\A[0-9a-f]{64}\z/) && path
	[path, hash]
end
saved_programs = CSV.read(program_manifest, headers: true, col_sep: "\t").to_h do |row|
	[row['program'], row['sha256']]
end
%w[baseline candidate].each do |variant|
	path = root + '/' + fixture + '/' + variant
	abort 'program absent from saved build identities: ' + path unless saved_programs.key?(path)
end
saved_identities = saved_build.merge(saved_programs)
saved_identities.each do |path, hash|
	abort 'differs from saved build identity: ' + path unless File.file?(path) && Digest::SHA256.file(path).hexdigest == hash
end
paths += saved_identities.keys + [build_manifest, program_manifest]
CODE
abort 'snapshot insertion anchor missing' unless source.include?(needle)
source = source.sub(needle, insert + needle)
source = source.sub('baseline=55ff6774\\ncandidate=constant-raw-offset', 'baseline_compiler_source=a0\\nlibrary_code=43671991\\nevidence_docs=55ff6774,4308ba98\\ncandidate=constant-raw-offset')
File.write(path, source)
