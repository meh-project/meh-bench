require 'csv';require 'digest';require 'open3'
b=File.expand_path(__dir__);r=File.expand_path('../../../bench/selfhost/results/arm64-string-result-accumulators-2026-10-22',b)
CSV.open(r+'/resources.tsv','w',col_sep:"\t") do |out|
 out << %w[role builder_bytes builder_section_bytes output_bytes output_section_bytes kernel_peak_rss_bytes native_periodic_max_rss_bytes kernel_peak_footprint_bytes ps_root_max_rss_bytes ps_tree_max_rss_bytes root_samples tree_samples build_entry_frame_bytes statement_entry_frame_bytes private_use_entry_frame_bytes]
 %w[baseline candidate].each do |role|
  c=b+'/memory/'+role
  summary=CSV.read(c+'/kernel-peak.tsv',headers:true,col_sep:"\t").first
  raw=CSV.read(c+'/kernel-rss.tsv',headers:true,col_sep:"\t")
  ps=CSV.read(c+'/rss.tsv',headers:true,col_sep:"\t")
  raise 'root identity/status' unless summary['root_pid']==File.read(c+'/compiler.pid').strip && summary['exit_status']=='0'
  raise 'native sample inventory' unless raw.size==Integer(summary['samples']) && raw.each_cons(2).all?{|a,z|Integer(a['root_kernel_peak_rss_bytes'])<=Integer(z['root_kernel_peak_rss_bytes'])}
  raise 'native RSS maximum' unless raw.map{|v|Integer(v['root_rss_bytes'])}.max==Integer(summary['sampled_peak_rss_bytes'])
  sections=lambda{|name|File.readlines(c+'/'+name+'-sections.txt').map{|l|m=l.match(/^\s+Section \S+: (\d+)/);m && Integer(m[1])}.compact.sum}
  asm=File.read(c+'/compiler-entry-frames.asm')
  frames=%w[buildDarwinArm64 arm64EmitStatementSequence arm64PrivateStringUse].map do |name|
   block=asm.split(/<\_#{name}>:\n/,2).fetch(1)
   total=0
   block.lines.each do |line|
    m=line.match(/\bsub\s+sp, sp, #(0x[0-9a-f]+)(?:, lsl #(\d+))?/)
    break unless m
    total += Integer(m[1]) << (m[2] ? Integer(m[2]) : 0)
   end
   raise 'missing entry frame '+name unless total>0
   total
  end
  out << [role,File.size(b+'/compiler-pairs/builders/'+role),sections.call('builder'),File.size(c+'/output'),sections.call('output'),summary['kernel_peak_rss_bytes'],summary['sampled_peak_rss_bytes'],summary['kernel_peak_footprint_bytes'],ps.map{|v|Integer(v['root_rss_bytes'])}.max,ps.map{|v|Integer(v['tree_rss_bytes'])}.max,raw.size,ps.size,*frames]
 end
end
old=File.expand_path('../arm64-local-list-stores',b);a=old+'/programmes.tar.gz'
raise 'original runtime archive' unless Digest::SHA256.file(a).hexdigest=='01beb487a352b4442b97fdaeff858414df93a73a097e647d3286d1316468b7dc'
capture=lambda{|*args|s,e,v=Open3.capture3(*args);raise e unless v.success?;s}
records=capture.call('tar','-xOf',a,'programmes.payload.sha256').lines.map{|l|h,p=l.chomp.split('  ',2);[p,h]}.to_h
name='programmes/paired-summary.tsv';data=capture.call('tar','-xOf',a,name)
raise 'original runtime table' unless Digest::SHA256.hexdigest(data)==records.fetch(name)
File.binwrite(r+'/original-programme-runtime.tsv',data)
File.write(b+'/resources-DONE',"Native peak/periodic sample identity, status, monotonicity and counts pass; phase/PS clocks and sample conservation checked separately. Sizes count actual sections, excluding PAGEZERO and LINKEDIT; entry frame sizes are static, not maximum stack usage. Original runtime table authenticated, not rerun.\n")
