require 'csv';require 'digest'
b=File.expand_path(__dir__)
def instructions(file,name)
 active=false;rows=[]
 File.foreach(file) do |line|
  if (head=line.match(/\A[0-9a-f]+ <([^>]+)>:/))
   break if active
   active=head[1]==name
   next
  end
  next unless active
  match=line.match(/\A[0-9a-f]+:\s+(.+)$/)
  next unless match
  text=match[1].gsub(/0x[0-9a-f]+\s+<([^>]+)>/) do
   target=Regexp.last_match(1)
   target=target.sub(name,'self') if target==name || target.start_with?(name+'+')
   '<'+target+'>'
  end
  rows << text.strip
 end
 raise 'function absent or empty: '+name if rows.empty?
 rows
end
CSV.open(b+'/helper-identity.tsv','w',col_sep:"\t") do |out|
 out << %w[role instructions frame_bytes normalised_instruction_sha256]
 [['baseline','oldSequence'],['candidate','newSequence']].each do |role,probe|
  actual=instructions(b+'/'+role+'-search.disasm','_mehfn.strings.indexOfSequence$string')
  tested=instructions(b+'/micro/functions.disasm','_'+probe+'$string')
  raise 'tested helper differs from compiler '+role unless actual==tested
  frame=actual.first[/sub\s+sp, sp, #(0x[0-9a-f]+)/,1] or raise 'entry frame absent'
  out << [role,actual.size,Integer(frame),Digest::SHA256.hexdigest(actual.join("\n")+"\n")]
 end
end
puts File.read(b+'/helper-identity.tsv')
