require 'csv'; require 'digest'
b=File.expand_path(__dir__)
CSV.open(b+'/compiler-costs.tsv','w',col_sep:"\t") do |out|
 out << %w[role executable_bytes loaded_section_bytes buildItems_entry_frame_bytes]
 %w[baseline fixed].each do |role|
  producer=role=='fixed' ? b+'/mehc' : File.expand_path('../arm64-fresh-concat/compiler-pairs/builders/baseline',b)
  sections=File.readlines(b+'/'+role+'-sections.txt').map{|l|m=l.match(/^\s+Section \S+: (\d+)/);m && Integer(m[1])}.compact.sum
  asm=File.read(b+'/'+role+'-buildItems.asm').split(/<_buildItems>:\n/,2).fetch(1)
  frame=0
  asm.lines.each do |line|
   m=line.match(/\bsub\s+sp, sp, #(0x[0-9a-f]+)(?:, lsl #(\d+))?/)
   break unless m
   frame+=Integer(m[1])<<(m[2] ? Integer(m[2]) : 0)
  end
  raise 'frame missing' unless frame>0
  out << [role,File.size(producer),sections,frame]
 end
end
puts File.read(b+'/compiler-costs.tsv')
