require 'csv'
require 'digest'
require 'json'
require 'rubygems/package'
require 'zlib'

root = File.dirname(__FILE__)
File.readlines(root+'/SHA256SUMS',chomp:true).each do |line|
	hash,path = line.split('  ',2)
	abort 'top-level hash differs: '+path unless Digest::SHA256.file(root+'/'+path).hexdigest == hash
end
entries = {}
Zlib::GzipReader.open(root+'/evidence.tar.gz') do |gzip|
	Gem::Package::TarReader.new(gzip) do |tar|
		tar.each do |entry|
			next if entry.directory?
			path = entry.full_name.delete_prefix('./')
			abort 'unsafe archive member' unless entry.file? && !path.start_with?('/') && !path.split('/').include?('..') && !entries.key?(path)
			abort 'unexpected binary/cache/output' if path.match?(%r{(?:^|/)cache[^/]*/|\.(?:out|gz|o|a|dylib)\z})
			entries[path] = entry.read.to_s
		end
	end
end
manifest = entries.fetch('SHA256SUMS').lines.map do |line|
	hash,path = line.chomp.split('  ',2)
	abort 'archive hash differs: '+path unless Digest::SHA256.hexdigest(entries.fetch(path)) == hash
	path
end
abort 'unmanifested archive member' unless manifest.sort == (entries.keys-['SHA256SUMS']).sort
CSV.parse(entries.fetch('INDEX.tsv'),headers:true,col_sep:"\t").each do |row|
	abort 'source/index hash differs' unless Digest::SHA256.hexdigest(entries.fetch(row['archive_path'])) == row['sha256']
end
roles = %w[B1 B2 C1 C2]
kind = {'B1'=>'baseline','B2'=>'baseline','C1'=>'candidate','C2'=>'candidate'}
williams = [%w[B1 C1 C2 B2],%w[C1 B2 B1 C2],%w[B2 C2 C1 B1],%w[C2 B1 B2 C1]]
schedule = [0,3,3,2,3,0,1,2,2,1,1,0].map { |index| williams[index] }
median = lambda { |values| a=values.sort; n=a.size; n.odd? ? a[n/2].to_f : (a[n/2-1]+a[n/2])/2.0 }
comparisons = [['pooled_candidate_vs_pooled_baseline',[0,1],[2,3]],['baseline_role2_vs_baseline_role1',[0],[1]],['candidate_role2_vs_candidate_role1',[2],[3]],['candidate_role1_vs_baseline_role1',[0],[2]],['candidate_role2_vs_baseline_role1',[0],[3]],['candidate_role1_vs_baseline_role2',[1],[2]],['candidate_role2_vs_baseline_role2',[1],[3]]]
measured_count = 0
warmup_count = 0
comparison_count = 0
primary = {}
[['confirmation',88,84],['followup',16,420]].each do |collection,count,rounds|
	configs = JSON.parse(entries.fetch(collection+'/cohorts.json'))
	abort 'configuration count differs' unless configs.size == count
	configs.each do |config|
		stem = collection+'/results/'+config['prefix']
		abort 'incomplete timer/report' unless %w[timing report].all? { |stage| entries.fetch(stem+'-'+stage+'.status').strip == '0' }
		warmup = CSV.parse(entries.fetch(stem+'-warmups.tsv'),headers:true,col_sep:"\t")
		samples = CSV.parse(entries.fetch(stem+'-samples.tsv'),headers:true,col_sep:"\t")
		abort 'sample count differs' unless warmup.size == 48 && samples.size == rounds*4 && config['rounds'] == rounds
		measured_count += samples.size
		warmup_count += warmup.size
		identities = CSV.parse(entries.fetch(stem+'-role-identities.tsv'),headers:true,col_sep:"\t").to_h { |row| [row['role'],row] }
		abort 'role identities differ' unless identities.keys.sort == roles.sort
		previous_role = 'START'
		previous_kind = 'none'
		(warmup.map { |row| row }+samples.map { |row| row }).each_slice(4).with_index do |group,index|
			round = index-12
			abort 'schedule differs' unless group.map { |row| row['role'] } == schedule[round%12]
			group.each_with_index do |row,position|
				role = row['role']
				identity = identities.fetch(role)
				abort 'sample metadata differs' unless row['round'].to_i == round && row['block'].to_i == round.div(12) && row['position'].to_i == position+1 && row['previous_role'] == previous_role && row['previous_exe_kind'] == previous_kind && row['exe_kind'] == kind.fetch(role) && row['exe_path'] == identity['executable'] && row['exe_sha256'] == identity['sha256'] && row['ns'].to_i > 0 && row['rss_bytes'].to_i > 0
				previous_role = role
				previous_kind = kind.fetch(role)
			end
		end
		matrix = samples.each_slice(4).map { |group| roles.map { |role| group.find { |row| row['role'] == role }['ns'].to_i } }
		reports = CSV.parse(entries.fetch(stem+'-comparisons.tsv'),headers:true,col_sep:"\t").to_h { |row| [row['comparison'],row] }
		abort 'missing report/calibration' unless reports.size == 7
		comparisons.each do |name,left,right|
			row = reports.fetch(name)
			a = matrix.flat_map { |round| left.map { |index| round[index] } }
			b = matrix.flat_map { |round| right.map { |index| round[index] } }
			paired = median.call(matrix.map { |round| 100*(median.call(right.map { |index| round[index] })/median.call(left.map { |index| round[index] })-1) })
			ratio = 100*(median.call(b)/median.call(a)-1)
			abort 'point estimate differs' unless (paired-row['paired_percent'].to_f).abs < 1e-9 && (ratio-row['pooled_median_ratio_percent'].to_f).abs < 1e-9
			comparison_count += 1
		end
		primary[[collection,config['fixture'],config['input']]] = reports.fetch('pooled_candidate_vs_pooled_baseline')
	end
end
abort 'totals differ' unless measured_count == 56448 && warmup_count == 4992 && comparison_count == 728
assessment = CSV.read(root+'/primary-summary.tsv',headers:true,col_sep:"\t")
abort 'assessment count differs' unless assessment.size == 88 && assessment.count { |row| row['evidence_collection'] == 'followup-v8' } == 16
assessment.each do |row|
	collection = row['evidence_collection'] == 'followup-v8' ? 'followup' : 'confirmation'
	report = primary.fetch([collection,row['mode'],row['input']])
	abort 'assessment differs' unless report.headers.all? { |key| row[key] == report[key] }
end
gate = CSV.read(root+'/regression-gate-samples.tsv',headers:true,col_sep:"\t")
measured = gate.select { |row| row['phase'] == 'measured' }
abort 'competitor sample counts differ' unless measured.size == 936 && gate.size-measured.size == 72
bounds = CSV.read(root+'/regression-gate-bound-proof.tsv',headers:true,col_sep:"\t")
abort 'competitor bound count differs' unless bounds.size == 8
bounds.each do |row|
	input = measured.select { |item| item['input_id'] == row['input_id'] }
	meh = input.select { |item| item['implementation'] == 'meh' }.map { |item| item['ns'].to_i }
	ref = input.select { |item| item['implementation'] == row['reference'] }.map { |item| item['ns'].to_i }
	abort 'competitor rejection bound differs' unless meh.size == 78 && ref.size == 78 && meh.min == row['minimum_meh_ns'].to_i && ref.max == row['maximum_reference_ns'].to_i && meh.min > ref.max && (meh.min.to_f/ref.max-row['minimum_possible_resampled_median_ratio'].to_f).abs < 1e-12
end
puts 'PASS: archive hashes; 104 compiler cohorts; 56,448 measured/4,992 warmup calls; all 728 point estimates; 88-row assessment; 936 competitor calls and eight strict rejection bounds.'
puts 'Confidence intervals and absent binary identities remain recorded evidence; this audit runs no applications.'
