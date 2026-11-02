require 'digest'
require 'json'
require 'csv'
require 'zlib'
require 'rubygems/package'
require 'stringio'
require 'tmpdir'
ROOT=File.dirname(File.expand_path(__FILE__))
def check(ok,message); abort(message) unless ok; end
def manifest(bytes)
 bytes.lines.map { |line| match=/\A([a-f0-9]{64})  (.+)\n?\z/.match(line); check(match,'invalid manifest line'); [match[2].strip,match[1]] }.to_h
end
def unpack(bytes)
 result={}
 Zlib::GzipReader.wrap(StringIO.new(bytes)) do |gz|
  Gem::Package::TarReader.new(gz) do |tar|
   tar.each do |entry|
    next if entry.directory?
    name=entry.full_name.sub(/\A\.\//,'')
    check(entry.file? && !name.start_with?('/') && !name.split('/').include?('..'),'unsafe archive entry')
    check(!result.key?(name),'duplicate archive entry');result[name]=entry.read
   end
  end
 end
 result
end
def table(bytes);CSV.parse(bytes,headers:true,col_sep:"\t").map { |row|row.to_h };end
def med(xs);s=xs.sort;n=s.size;check(n>0,'empty median');n.odd? ? s[n/2].to_f : (s[n/2-1]+s[n/2])/2.0;end
def close(a,b);check((a.to_f-b.to_f).abs<0.0000015,"estimate mismatch #{a} #{b}");end
top=manifest(File.read(ROOT+'/SHA256SUMS'))
check(top.keys.sort==Dir.children(ROOT).select { |x|File.file?(ROOT+'/'+x)&&x!='SHA256SUMS' }.sort,'top file set differs')
top.each { |name,sha|check(Digest::SHA256.file(ROOT+'/'+name).hexdigest==sha,'top hash mismatch '+name) }
files=unpack(File.binread(ROOT+'/evidence.tar.gz'));content=manifest(files.fetch('CONTENT-SHA256SUMS'))
check(content.keys.sort==(files.keys-['CONTENT-SHA256SUMS']).sort,'archive file set differs')
content.each { |name,sha|check(Digest::SHA256.hexdigest(files.fetch(name))==sha,'archive hash mismatch '+name) }
files.each do |name,bytes|
 check(!['7f454c46','cffaedfe','feedfacf','cafebabe'].include?(bytes.byteslice(0,4).to_s.unpack('H*').first),'binary payload '+name)
 check(!name.match(/\.(?:o|a|dylib|artifact|key|input|out)\z/),'excluded payload '+name)
 check(!name.end_with?('.gz')||name=='historical/three-role/evidence.tar.gz','unexpected compressed payload '+name)
end
old='historical/three-role/'
manifest(files.fetch(old+'SHA256SUMS')).each { |name,sha|check(Digest::SHA256.hexdigest(files.fetch(old+name))==sha,'historical hash mismatch') }
unpack(files.fetch(old+'evidence.tar.gz')).each_key { |name|check(!name.match(/\.(?:o|a|dylib|input|out|gz)\z/),'historical excluded payload '+name) }
historical_counts=table(files.fetch(old+'sample-counts.tsv'))
check(historical_counts.map { |r|r['timed_executions'].to_i }.inject(0,:+)==69804&&historical_counts.map { |r|r['warmup_executions'].to_i }.inject(0,:+)==3852,'historical counts differ')
programs=table(File.read(ROOT+'/neutral-program-identities.tsv'))
check(programs.size==8,'expected8 program identities')
%w[memory compress].each do |mode|
 rows=programs.select { |r|r['mode']==mode };check(rows.size==2&&rows.map { |r|[r['bytes'],r['sha256']] }.uniq.size==1,'negative control differs')
end
base='controlled/';configs=JSON.parse(files.fetch(base+'metadata/confirmed-cohorts.json'))
check(configs.size==44&&configs.group_by { |c|c['fixture'] }.transform_values(&:size)=={'stream'=>22,'coroutine'=>22},'cohort selection differs')
check(JSON.parse(files.fetch(base+'metadata/followup-cohorts.json')).empty?,'followup selected')
check(table(File.read(ROOT+'/controlled-followup-selection.tsv')).empty?,'nonempty followup table')
comparisons=table(File.read(ROOT+'/controlled-all-comparisons.tsv'));check(comparisons.size==308,'comparison count')
roles=%w[B1 B2 C1 C2]
williams=[%w[B1 C1 C2 B2],%w[C1 B2 B1 C2],%w[B2 C2 C1 B1],%w[C2 B1 B2 C1]]
schedule=[0,3,3,2,3,0,1,2,2,1,1,0].map { |i|williams[i] }
definitions=[['pooled_candidate_vs_pooled_baseline',[0,1],[2,3]],['baseline_role2_vs_baseline_role1',[0],[1]],['candidate_role2_vs_candidate_role1',[2],[3]],['candidate_role1_vs_baseline_role1',[0],[2]],['candidate_role2_vs_baseline_role1',[0],[3]],['candidate_role1_vs_baseline_role2',[1],[2]],['candidate_role2_vs_baseline_role2',[1],[3]]]
bootstrap=ARGV==['--bootstrap'];check(ARGV.empty?||bootstrap,'usage: ruby audit.rb [--bootstrap]')
work=Dir.mktmpdir('single-init-audit-')
begin
 if bootstrap
  %w[common.rb statistics.rb].each { |n|File.write(work+'/'+n,files.fetch(base+'drivers/'+n)) }
  require work+'/statistics'
 end
 measured=0;warmups=0;eligible=0
 configs.each do |config|
  check(config['rounds']==84,'round count differs');prefix=base+'cohorts/'+config.fetch('prefix')
  saved_config=JSON.parse(files.fetch(prefix+'-config.json'))
  check(saved_config['warmup_rounds']==12&&saved_config['block_rounds']==12&&saved_config['schedule']==schedule,'saved configuration differs')
  %w[timing report].each { |kind|check(files.fetch(prefix+'-'+kind+'.status').strip=='0','nonzero status') }
  manifest(files.fetch(prefix+'-data.sha256')).each { |path,sha|check(Digest::SHA256.hexdigest(files.fetch(base+'cohorts/'+File.basename(path)))==sha,'raw seal mismatch') }
  warm=table(files.fetch(prefix+'-warmups.tsv'));raw=table(files.fetch(prefix+'-samples.tsv'))
  check(warm.size==48&&raw.size==336,'raw counts differ');measured+=raw.size;warmups+=warm.size
  matrix=Array.new(84) { Array.new(4) };previous='START';previous_kind='none'
  (warm+raw).each_with_index do |row,i|
   round=i/4-12;position=i%4;role=schedule[round%12][position];kind=role.start_with?('B') ? 'baseline' : 'candidate'
   program=programs.find { |p|p['mode']==config['fixture']&&p['variant']==kind }
   check(row['round'].to_i==round&&row['block'].to_i==round.div(12)&&row['position'].to_i==position+1&&row['role']==role,'schedule mismatch')
   check(row['previous_role']==previous&&row['previous_exe_kind']==previous_kind,'predecessor mismatch')
   check(row['exe_kind']==kind&&row['exe_path']==program['program']&&row['exe_sha256']==program['sha256'],'endpoint mismatch')
   check(row['input']==config['input']&&row['output_path'].to_s.empty?&&row['ns'].to_i>0,'invalid observation')
   matrix[round][roles.index(role)]=row['ns'].to_i if round>=0
   previous=role;previous_kind=kind
  end
  local=table(files.fetch(prefix+'-comparisons.tsv'))
  check(local.map { |r|r['comparison'] }==definitions.map(&:first),'comparison definitions differ')
  local.each_with_index do |row,i|
   name,left,right=definitions[i];check(comparisons.include?(row.merge('cohort'=>config['name'])),'comparison aggregate differs')
   paired=med(matrix.map { |r|100*(med(right.map { |j|r[j] })/med(left.map { |j|r[j] })-1) })
   ratio=100*(med(matrix.flat_map { |r|right.map { |j|r[j] } })/med(matrix.flat_map { |r|left.map { |j|r[j] } })-1)
   close(row['paired_percent'],paired);close(row['pooled_median_ratio_percent'],ratio)
   check(row['rounds']=='84'&&row['blocks']=='7'&&row['bootstrap_draws']=='10000'&&row['seed']=='20261018','statistics settings differ')
   unless [1,2].include?(i)
    check(paired<=0&&ratio<=0,'positive eligible point');eligible+=1
   end
   if bootstrap
    result=FourRole.compare(matrix,left,right)
    {'paired_low95'=>:paired_low,'paired_high95'=>:paired_high,'ratio_low95'=>:ratio_low,'ratio_high95'=>:ratio_high}.each { |column,key|close(row[column],result[key]) }
   end
  end
 end
 check(measured==14784&&warmups==2112&&eligible==220,'total counts differ')
 index=JSON.parse(File.read(ROOT+'/INDEX.json'))
 check(index['archive_files']==files.size&&index['archive_sha256']==Digest::SHA256.file(ROOT+'/evidence.tar.gz').hexdigest,'index mismatch')
 puts "PASS: #{files.size} archive records;44 cohorts;14784 measured+2112 warmup calls;308 comparisons;220 nonpositive eligible point pairs;0 selected followups."
 puts(bootstrap ? 'All 10000-draw joint whole-block confidence intervals reproduced.' : 'Confidence intervals preserved and hashed; use --bootstrap to reproduce all intervals.')
 puts 'Binary/input payloads are excluded; recorded identities are checked without requiring original absolute paths.'
ensure
 require 'fileutils';FileUtils.remove_entry(work)
end
