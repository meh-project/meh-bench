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
configs = [['timing',88],['followup',21]].flat_map do |collection,count|
	rows = JSON.parse(entries.fetch(collection+'/cohorts.json'))
	abort 'unexpected cohort count' unless rows.size == count
	rows.map { |row| [collection,row] }
end
recorded = {}
[['timing','confirmation-all-comparisons.tsv'],['followup','followup-all-comparisons.tsv']].each do |collection,path|
	CSV.read(root+'/'+path, headers:true, col_sep:"\t").group_by { |row| row['cohort'] }.each { |name,rows| recorded[[collection,name]] = rows }
end
abort 'unexpected comparison count' unless recorded.values.sum(&:size) == 763
measured_count = 0
warmup_count = 0
eligible_count = 0
positive = Hash.new { |h,k| h[k]=[] }
configs.each do |collection,config|
	stem = collection+'/results/'+config.fetch('prefix')
	abort 'incomplete timer/report' unless %w[timing report].all? { |stage| entries.fetch(stem+'-'+stage+'.status').strip == '0' }
	warmups = CSV.parse(entries.fetch(stem+'-warmups.tsv'), headers:true, col_sep:"\t")
	samples = CSV.parse(entries.fetch(stem+'-samples.tsv'), headers:true, col_sep:"\t")
	rounds = collection=='timing' ? 84 : 420
	abort 'unexpected sample count' unless warmups.size == 48 && samples.size == rounds*4 && config['rounds'] == rounds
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
			positive[collection] << config['name'] if paired > 0 || ratio > 0
		end
	end
end
%w[timing followup].each do |collection|
 saved=JSON.parse(entries.fetch(collection+'/followup-selection.json')).map { |c|c['name'] }.sort
 abort 'positive-point selection differs' unless saved==positive[collection].uniq.sort
end
followups=configs.select { |collection,c| collection=='followup' }.map { |collection,c|c['name'] }.sort
abort 'original selections not all followed up' unless followups==positive['timing'].uniq.sort
abort 'unexpected total counts' unless measured_count==64848 && warmup_count==5232 && eligible_count==545
accepted = CSV.read(root+'/assessment-primary-summary.tsv',headers:true,col_sep:"\t")
abort 'unexpected assessment summary' unless accepted.size == 88 && accepted.count { |row| row['collection']=='followup' } == 21
accepted.each do |row|
	report = recorded.fetch([row['collection'],row['cohort']]).find { |r| r['comparison'] == 'pooled_candidate_vs_pooled_baseline' }
	abort 'assessment summary differs' unless report.headers.all? { |name| row[name] == report[name] }
end
abort 'retained aggregate loss interval' unless accepted.none? { |r| r['paired_low95'].to_f>0 || r['ratio_low95'].to_f>0 }
compression=accepted.select { |r| r['mode']=='compress' }
abort 'compression interval gain differs' unless compression.size==22 && compression.all? { |r| r['paired_high95'].to_f<0 && r['ratio_high95'].to_f<0 }
source_prefix='source/compiler-'
baseline=entries.keys.select { |p|p.start_with?(source_prefix+'baseline/') }
changes=baseline.select do |p|
 candidate=p.sub(source_prefix+'baseline/',source_prefix+'candidate/')
 entries.fetch(p)!=entries.fetch(candidate)
end.map { |p|p.delete_prefix(source_prefix+'baseline/') }.sort
abort 'unexpected compiler source delta' unless changes==%w[mehc/arm64_backend.meh mehc/arm64_list_lifetimes.meh]
semantics=CSV.parse(entries.fetch('experiment/semantic-status.tsv'),headers:true,col_sep:"\t")
abort 'semantic ledger differs' unless semantics.size==64 && semantics.all? { |r|r['result']=='PASS' }
exact=CSV.parse(entries.fetch('build-and-validation/exact-output.tsv'),headers:true,col_sep:"\t")
abort 'exact decoding ledger differs' unless exact.size==88 && exact.all? { |r|r['result']=='byte-exact; zero leaks' }
control=JSON.parse(entries.fetch('experiment/field-compound-control.json'))
abort 'inherited failure control differs' unless control.fetch('statuses').values==[2,2,2]
puts 'PASS: archive hashes; 109 balanced cohorts; 64,848 measured and 5,232 warmup calls; all 763 point estimates and 545 eligible selections; all 21 selected follow-ups; 88-row separate-cohort assessment; 22 compression gains and no aggregate loss intervals; semantic and exact-output ledgers.'
puts 'Confidence intervals, the inherited fixture failure and absent binary identities are recorded evidence; this audit does not recompute intervals or run applications.'
