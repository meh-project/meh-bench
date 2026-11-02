require 'csv'
require 'digest'
require 'json'
require 'rubygems/package'
require 'zlib'

root = File.dirname(__FILE__)
File.readlines(root+'/SHA256SUMS', chomp:true).each do |line|
	hash, path = line.split('  ', 2)
	abort 'top-level identity changed: '+path unless Digest::SHA256.file(root+'/'+path).hexdigest == hash
end
entries = {}
Zlib::GzipReader.open(root+'/evidence.tar.gz') do |gzip|
	Gem::Package::TarReader.new(gzip) do |tar|
		tar.each do |entry|
			next if entry.directory?
			path = entry.full_name.delete_prefix('./')
			abort 'invalid archive member' unless entry.file? && !path.start_with?('/') && !path.split('/').include?('..') && !entries.key?(path)
			abort 'binary/cache/corpus archive member' if path.match?(/(?:^|\/)(?:cache[^\/]*|programs|mixed-edges|stdlib-baseline|stdlib-candidate)(?:\/|$)/)
			entries[path] = entry.read.to_s
		end
	end
end
manifest = entries.fetch('SHA256SUMS').lines.map do |line|
	hash, path = line.chomp.split('  ', 2)
	abort 'archive identity changed: '+path unless Digest::SHA256.hexdigest(entries.fetch(path)) == hash
	path
end
abort 'unmanifested archive file' unless manifest.sort == (entries.keys-['SHA256SUMS']).sort
CSV.parse(entries.fetch('INDEX.tsv'), headers:true, col_sep:"\t").each do |row|
	abort 'archived source identity changed' unless Digest::SHA256.hexdigest(entries.fetch(row['archive_path'])) == row['sha256']
end
roles = %w[B1 B2 C1 C2]
kind = {'B1'=>'baseline','B2'=>'baseline','C1'=>'candidate','C2'=>'candidate'}
williams = [%w[B1 C1 C2 B2],%w[C1 B2 B1 C2],%w[B2 C2 C1 B1],%w[C2 B1 B2 C1]]
schedule = [0,3,3,2,3,0,1,2,2,1,1,0].map { |index| williams[index] }
positions = Hash.new(0)
predecessors = Hash.new(0)
schedule.each { |row| row.each_with_index { |role,index| positions[[role,index]] += 1 } }
sequence = schedule.flatten
sequence.each_with_index { |role,index| predecessors[[sequence[index-1],role]] += 1 }
abort 'unbalanced schedule' unless positions.size == 16 && positions.values.uniq == [3] && predecessors.size == 12 && predecessors.values.uniq == [4]
median = lambda do |values|
	ordered = values.sort
	n = ordered.size
	n.odd? ? ordered[n/2].to_f : (ordered[n/2-1]+ordered[n/2])/2.0
end
comparisons = [['pooled_candidate_vs_pooled_baseline',[0,1],[2,3]],['baseline_role2_vs_baseline_role1',[0],[1]],['candidate_role2_vs_candidate_role1',[2],[3]],['candidate_role1_vs_baseline_role1',[0],[2]],['candidate_role2_vs_baseline_role1',[0],[3]],['candidate_role1_vs_baseline_role2',[1],[2]],['candidate_role2_vs_baseline_role2',[1],[3]]]
configs = [['timing',22]].flat_map do |collection,count|
	rows = JSON.parse(entries.fetch(collection+'/cohorts.json'))
	abort 'unexpected cohort count' unless rows.size == count
	rows.map { |row| [collection,row] }
end
recorded = {}
[['timing','all-comparisons.tsv']].each do |collection,path|
	CSV.read(root+'/'+path, headers:true, col_sep:"\t").group_by { |row| row['cohort'] }.each { |name,rows| recorded[[collection,name]] = rows }
end
abort 'unexpected comparison count' unless recorded.values.sum(&:size) == 154
measured_count = 0
warmup_count = 0
eligible_count = 0
configs.each do |collection,config|
	stem = collection+'/results/'+config.fetch('prefix')
	abort 'incomplete timer/report' unless %w[timing report].all? { |stage| entries.fetch(stem+'-'+stage+'.status').strip == '0' }
	warmups = CSV.parse(entries.fetch(stem+'-warmups.tsv'), headers:true, col_sep:"\t")
	samples = CSV.parse(entries.fetch(stem+'-samples.tsv'), headers:true, col_sep:"\t")
	abort 'unexpected sample count' unless warmups.size == 48 && samples.size == 336 && config['rounds'] == 84
	measured_count += samples.size
	warmup_count += warmups.size
	identities = CSV.parse(entries.fetch(stem+'-role-identities.tsv'), headers:true, col_sep:"\t").to_h { |row| [row['role'],row] }
	abort 'role metadata differs' unless identities.keys.sort == roles.sort
	abort 'roles do not share exactly two physical executable identities' unless kind.values.uniq.all? { |variant| identities.values.select { |row| row['executable_kind'] == variant }.map { |row| [row['executable'],row['sha256']] }.uniq.size == 1 }
	previous_role = 'START'
	previous_kind = 'none'
	(warmups.map { |row| row }+samples.map { |row| row }).each_slice(4).with_index do |group,index|
		round = index-12
		abort 'role order differs' unless group.map { |row| row['role'] } == schedule[round%12]
		group.each_with_index do |row,position|
			role = row['role']
			identity = identities.fetch(role)
			abort 'raw sample metadata differs' unless row['round'].to_i == round && row['block'].to_i == round.div(12) && row['position'].to_i == position+1 && row['previous_role'] == previous_role && row['previous_exe_kind'] == previous_kind && row['exe_kind'] == kind.fetch(role) && row['exe_path'] == identity['executable'] && row['exe_sha256'] == identity['sha256'] && row['ns'].to_i > 0 && row['rss_bytes'].to_i > 0
			previous_role = role
			previous_kind = kind.fetch(role)
		end
	end
	matrix = samples.each_slice(4).map { |group| roles.map { |role| group.find { |row| row['role'] == role }['ns'].to_i } }
	reports = recorded.fetch([collection,config['name']]).to_h { |row| [row['comparison'],row] }
	abort 'missing comparison/calibration' unless reports.size == 7
	comparisons.each do |name,left,right|
		row = reports.fetch(name)
		a = matrix.flat_map { |round| left.map { |index| round[index] } }
		b = matrix.flat_map { |round| right.map { |index| round[index] } }
		changes = matrix.map { |round| 100*(median.call(right.map { |index| round[index] })/median.call(left.map { |index| round[index] })-1) }
		paired = median.call(changes)
		ratio = 100*(median.call(b)/median.call(a)-1)
		abort 'point estimate differs' unless (paired-row['paired_percent'].to_f).abs <= 0.000001 && (ratio-row['pooled_median_ratio_percent'].to_f).abs <= 0.000001
		if name == 'pooled_candidate_vs_pooled_baseline' || name.match?(/\Acandidate_role[12]_vs_baseline_role[12]\z/)
			eligible_count += 1
			abort 'positive raw point estimate requires follow-up' if paired > 0 || ratio > 0
		end
	end
end
%w[timing].each do |collection|
	abort 'unexpected follow-up selection' unless JSON.parse(entries.fetch(collection+'/followup-selection.json')).empty?
end
abort 'unexpected total counts' unless measured_count == 7392 && warmup_count == 1056 && eligible_count == 110
accepted = CSV.read(root+'/primary-summary.tsv',headers:true,col_sep:"\t")
abort 'unexpected assessment summary' unless accepted.size == 22
accepted.each do |row|
	report = recorded.fetch(['timing',row['cohort']]).find { |r| r['comparison'] == 'pooled_candidate_vs_pooled_baseline' }
	abort 'assessment summary differs' unless report.headers.all? { |name| row[name] == report[name] }
end
programs = CSV.read(root+'/program-identities.tsv',headers:true,col_sep:"\t").group_by { |row| row['mode'] }
%w[memory stream coroutine].each do |mode|
 abort 'decoder controls differ' unless programs.fetch(mode).map { |r| [r['bytes'],r['sha256']] }.uniq.size == 1
end
%w[deflate/deflate.meh gzip/compress.meh gzip/stream.meh].each do |path|
 baseline=entries.fetch('source/baseline/'+path)
 candidate=entries.fetch('source/candidate/'+path)
 removed=baseline.lines.select { |line| line.strip.match?(/\A(?:self\.)?scratch\.init\(\)\z/) }
 abort 'unexpected source change' unless removed.size==1 && baseline.lines.reject { |line| removed.include?(line) }.join==candidate
end
production=CSV.parse(entries.fetch('production/exact-output.tsv'),headers:true,col_sep:"\t")
abort 'missing final exact checks' unless production.size==22 && production.all? { |row| row['result']=='byte-identical; system gzip exact decode; zero leaks' }
abort 'nonnegative retained interval' unless accepted.all? { |row| row['paired_high95'].to_f<0 && row['ratio_high95'].to_f<0 }
puts 'PASS: archive hashes; 22 balanced cohorts; 7,392 measured and 1,056 warmup calls; all 154 point estimates; all 110 eligible comparisons nonpositive; identical decoder controls and all 22 final exact-output checks.'
puts 'Confidence intervals and absent binary identities are recorded evidence; this audit does not recompute intervals or run applications.'
