require 'open3'
require 'digest'
require 'fileutils'

# This is a static instruction inventory, not a live stack-depth measurement.
# Summing decrements can overcount mutually exclusive paths and omits dynamic
# amounts. Keep other SP writes visible rather than inventing a frame size.
def stack_adjustment(instruction)
	if (m = /^sub\s+sp,\s*sp,\s*#(\d+)(?:,\s*lsl\s*#(\d+))?$/.match(instruction))
		return [Integer(m[1]) << Integer(m[2] || '0'), 0]
	end
	if (m = /\[sp,\s*#-(\d+)\]!/.match(instruction))
		return [Integer(m[1]), 0]
	end
	if instruction =~ /\[sp\],\s*#-\d+/
		return [Integer(instruction[/\[sp\],\s*#-(\d+)/, 1]), 0]
	end
	# Positive constant deallocation and post-index increments are understood.
	return [0, 0] if instruction =~ /^add\s+sp,\s*sp,\s*#\d+(?:,\s*lsl\s*#\d+)?$/
	return [0, 0] if instruction =~ /\[sp,\s*#\d+\]!|\[sp\],\s*#\d+$/
	return [0, 1] if instruction =~ /^\S+\s+sp,/ || instruction =~ /\[sp(?:,.*?)?\]!|\[sp\],/
	[0, 0]
end

require 'csv'

# Linker start records delimit regions even when strip removed their names.
# Preserve an unnamed prefix, and reject incomplete or inconsistent boundaries.
def image_regions(text, starts, boundary_kind='linker-start')
 instructions=[]
 in_text=false
 text.each_line do |line|
  if line.start_with?('Disassembly of section ')
   in_text=line.strip=='Disassembly of section __TEXT,__text:'
   next
  end
  next unless in_text
  match=/^\s*([0-9a-f]+):\s+(\S.*)$/.match(line)
  next unless match
  instructions<<[Integer(match[1],16),match[2].split(';',2).first.strip]
 end
 raise 'missing text or linker starts' if instructions.empty? || starts.empty?
 addresses=instructions.map(&:first)
 raise 'unordered instruction addresses' unless addresses==addresses.sort.uniq
 raise 'unordered linker starts' unless starts==starts.sort.uniq
 raise 'linker starts do not match text instruction addresses' unless (starts-addresses).empty?
 boundaries=starts.dup
 prefix=addresses.first<boundaries.first
 boundaries.unshift(addresses.first) if prefix
 counts=boundaries.map{[0,0,0]}
 index=0
 instructions.each do |address,instruction|
  index+=1 while index+1<boundaries.size && boundaries[index+1]<=address
  decrement,other=stack_adjustment(instruction)
  counts[index][0]+=1
  counts[index][1]+=decrement
  counts[index][2]+=other
 end
 raise 'empty or incomplete region inventory' unless counts.all?{|row|row[0]>0} && counts.map(&:first).inject(0,:+)==instructions.size
 boundaries.each_with_index.map{|address,i|[address,prefix && i==0 ? 'unnamed-prefix' : boundary_kind,*counts[i]]}
end
# Unwind records can delimit coarser ranges; never call them source functions.
def unwind_region_starts(headers, unwind)
 bases=headers.scan(/^\s*segname\s+__TEXT\s*\n\s*vmaddr\s+(0x[0-9a-f]+)\s*$/)
 sections=headers.scan(/^\s*sectname\s+__text\s*\n\s*segname\s+__TEXT\s*\n\s*addr\s+(0x[0-9a-f]+)\s*\n\s*size\s+(0x[0-9a-f]+)\s*$/)
 raise 'ambiguous or absent text metadata' unless bases.size==1 && sections.size==1
 base=Integer(bases[0][0],16)
 first=Integer(sections[0][0],16)
 size=Integer(sections[0][1],16)
 raise 'empty text section' unless size>0
 records=unwind.scan(/^\s*\[\d+\]:\s*function offset=(0x[0-9a-f]+),\s*encoding(?:\[\d+\])?=/).map{|m|base+Integer(m[0],16)}
 starts,outside=records.partition{|address|address>=first && address<first+size}
 raise 'no usable unwind ranges' if starts.empty?
 [starts,records.size,outside.size]
end

if ARGV == ['--self-test']
	{
		'sub sp, sp, #144' => [144, 0],
		'sub sp, sp, #2, lsl #12' => [8192, 0],
		'stp x29, x30, [sp, #-32]!' => [32, 0],
		'str x0, [sp], #-16' => [16, 0],
		'add sp, sp, #144' => [0, 0],
		'ldp x29, x30, [sp], #32' => [0, 0],
		'sub sp, sp, x9' => [0, 1],
		'mov sp, x29' => [0, 1],
		'ldr x0, [sp, #64]' => [0, 0],
		'str x0, [sp, #16]' => [0, 0]
	}.each { |instruction, expected| raise instruction unless stack_adjustment(instruction) == expected }
 sample="Disassembly of section __TEXT,__text:\n1000: sub sp, sp, #16\n1004: ret\n1008: sub sp, sp, #32\n100c: ret\n"
 {
  [0x1000,0x1008]=>[[0x1000,'linker-start',2,16,0],[0x1008,'linker-start',2,32,0]],
  [0x1008]=>[[0x1000,'unnamed-prefix',2,16,0],[0x1008,'linker-start',2,32,0]]
 }.each{|starts,expected|raise "region control #{starts}" unless image_regions(sample,starts)==expected}
 [[],[0x1000,0x1002],[0x1008,0x1000],[0x1000,0x1000],[0x1010]].each do |starts|
  rejected=false
  begin
   image_regions(sample,starts)
  rescue RuntimeError
   rejected=true
  end
  raise "accepted invalid region control #{starts}" unless rejected
 end
 headers="segname __TEXT\nvmaddr 0x100000000\nSection\nsectname __text\nsegname __TEXT\naddr 0x100001000\nsize 0x20\n"
 unwind="[0]: function offset=0x00001000, encoding[0]=0x04000000\n[1]: function offset=0x00001010, encoding[1]=0x04000001\n[2]: function offset=0x00001020, encoding[2]=0x00000000\n"
 expected=[[0x100001000,0x100001010],3,1]
 raise 'unwind text bounds/offset control' unless unwind_region_starts(headers,unwind)==expected
 [[headers.sub('segname __TEXT','segname __DATA'),unwind],[headers.sub('sectname __text','sectname __other'),unwind],[headers,''],[headers,"[0]: function offset=0x00002000, encoding[0]=0x0\n"]].each do |head,data|
  rejected=false
  begin
   unwind_region_starts(head,data)
  rescue RuntimeError
   rejected=true
  end
  raise 'accepted invalid unwind metadata control' unless rejected
 end
 raise 'coarse boundary label control' unless image_regions(sample,[0x1000,0x1008],'unwind-record').all?{|row|row[1]=='unwind-record'}
 puts 'Ten SP controls, seven linker-boundary controls and six unwind-metadata controls passed'
	exit
end
base='/tmp/meh-arm64-resume-20261020/bloat-review'
work=base+'/single-bit-branches'
prepared=work+'/programmes'
out=work+'/image-stack-analysis-v2'
root='/Users/orb/src/meh'
raise 'ordinary cohort must finish before diagnostics' unless File.file?(work+'/PROGRAMMES_MEASURED') && File.file?(prepared+'/READY')
raise 'analysis output already exists' if File.exist?(out)
FileUtils.mkdir_p(out)

def capture(arguments,target)
 stdout,stderr,status=Open3.capture3(*arguments)
 raise "command failed #{arguments.inspect}: #{stderr}" unless status.success? && stderr.empty?
 File.binwrite(target,stdout)
 stdout
end

def verify_inputs(prepared,root,out,phase)
 %w[compiler fixtures prepared-inputs programs source-files].each do |manifest|
  stdout,stderr,status=Open3.capture3('shasum','-a','256','-c',prepared+'/'+manifest+'.sha256',chdir:root)
  File.write(out+'/'+manifest+'-'+phase+'-check',stdout+stderr)
  raise "input identity failed: #{manifest}/#{phase}" unless status.success?
 end
end
verify_inputs(prepared,root,out,'before')
fixtures=File.readlines(prepared+'/fixtures.txt',chomp:true)
backends=File.readlines(prepared+'/backends.txt',chomp:true)
raise 'unexpected fixture/backend inventory' unless fixtures.size==13 && fixtures.uniq.size==13 && backends.sort==%w[baseline-direct darwin-arm64 llvm]
objdump,stderr,status=Open3.capture3('sh',root+'/scripts/llvm-tool.sh','llvm-objdump')
raise 'cannot resolve disassembler' unless status.success? && stderr.empty?
objdump=objdump.strip
inputs=[__FILE__,objdump]
rows=[]
fixtures.each do |fixture|
 backends.each do |backend|
  cell=out+'/'+fixture+'/'+backend
  FileUtils.mkdir_p(cell)
  image=prepared+'/builds/'+fixture+'/'+backend+'/program'
  starts_text=capture([objdump,'--macho','--function-starts=addrs',image],cell+'/function-starts.txt')
  starts=starts_text.each_line.map{|line|line.strip}.select{|line|line.match?(/\A[0-9a-f]{16}\z/)}.map{|line|Integer(line,16)}
  text=capture([objdump,'-d','--no-show-raw-insn','--no-print-imm-hex',image],cell+'/disassembly.txt')
  kind='linker-start'
  if starts.empty?
   headers=capture([objdump,'--macho','--private-headers',image],cell+'/private-headers.txt')
   unwind=capture([objdump,'--macho','--unwind-info',image],cell+'/unwind-info.txt')
   starts,total,outside=unwind_region_starts(headers,unwind)
   kind='unwind-record'
   File.write(cell+'/boundary-policy',"No linker starts. Use #{starts.size} in-text unwind records; #{outside}/#{total} records outside __text excluded explicitly. Regions can span multiple functions; not exact frame sizes.\n")
  else
   File.write(cell+'/boundary-policy',"Use #{starts.size} linker function-start records; source function names unavailable. Not exact frame sizes.\n")
  end
  regions=image_regions(text,starts,kind)
  rows.concat(regions.map{|region|[fixture,backend,*region]})
  inputs<<image
 end
end
CSV.open(out+'/regions.tsv','w',col_sep:"\t") do |csv|
 csv<<%w[fixture backend address boundary instructions constant_sp_decrements_bytes other_sp_writes]
 rows.each{|row|csv<<row[0,2]+[row[2].to_s(16)]+row[3..-1]}
end
CSV.open(out+'/summary.tsv','w',col_sep:"\t") do |csv|
 csv<<%w[fixture backend regions unnamed_prefixes instructions maximum_region_constant_sp_decrements_bytes other_sp_writes]
 rows.group_by{|row|row[0,2]}.sort.each do |key,group|
  csv<<key+[group.size,group.count{|row|row[3]=='unnamed-prefix'},group.map{|row|row[4]}.inject(0,:+),group.map{|row|row[5]}.max,group.map{|row|row[6]}.inject(0,:+)]
 end
end
File.write(out+'/inputs.sha256',inputs.sort.map{|file|"#{Digest::SHA256.file(file).hexdigest}  #{file}\n"}.join)
File.write(out+'/policy.txt',"Reuse all39 already-validated prepared executables after ordinary measurements complete; no compiler build or programme execution. Prefer LC_FUNCTION_STARTS for linked __TEXT,__text. Where disabled, use compact-unwind record starts inside the actual text section and label them unwind-record; excluded out-of-text metadata is counted. Unwind regions can combine functions and are not directly comparable to linker-function regions. Any unnamed prefix is explicit; every instruction is assigned once. Reject missing, unordered or non-instruction starts. Coverage includes linked runtime/native code on all backends, unlike target-object-only inventories. Region starts are linker records, not a proof of source function identity. Constant SP decrements are sums across textual instructions, not exact frames, live stack depth, recursion, heap or RSS; mutually exclusive paths can overcount, dynamic writes are separately counted. No named target-function or whole-image equivalence claim.\n")
verify_inputs(prepared,root,out,'after')
stdout,stderr,status=Open3.capture3('shasum','-a','256','-c',out+'/inputs.sha256')
File.write(out+'/closing-tool-image-check',stdout+stderr)
raise 'tools/images changed during analysis' unless status.success?
File.write(out+'/DONE',"All39 linked-image region inventories and closing identities pass. No new builds; review coverage and other SP writes before interpretation.\n")
puts 'All39 prepared image stack-adjustment inventories complete; not exact frame measurements'
