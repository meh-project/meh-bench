require 'digest';require 'fileutils';require 'open3'
b=File.expand_path(__dir__);old=File.expand_path('../arm64-cpu-after-encl3',b)
a=old+'/evidence.tar.gz'
raise 'prior tools archive' unless Digest::SHA256.file(a).hexdigest=='20cdc962d76d5146a96ee127880b9c7935b26a654d8e1fded2cf4cf134ada0bc'
s,e,v=Open3.capture3('tar','-xOf',a,'payload.sha256');raise e unless v.success?
records=s.lines.map{|l|h,p=l.chomp.split('  ',2);[p,h]}.to_h
%w[read-profile.rb callers.rb controls.rb probe.c record.sh].each do |name|
 raise 'tool differs '+name unless Digest::SHA256.file(old+'/'+name).hexdigest==records.fetch(name)
 FileUtils.cp(old+'/'+name,b+'/'+name)
end
s=File.read(b+'/record.sh').gsub('evidence/arm64-cpu-after-encl3','evidence/arm64-cpu-after-frame-exits').sub('350000000','200000000')
# The previous complete trace/XML/working-output run used far below 200 MB.
# Keep the 3 GB ceiling and check a bounded export reserve before each export.
s=s.gsub('xctrace export --input', "(( $(du -sk \"$root/.bench-work\" | awk '{print $1}') * 1024 + 60000000 < 3000000000 )) || exit 1\nxctrace export --input")
s=s.sub('unset MEH_BACKEND', 'shasum -a 256 "$(command -v xctrace)" "$(command -v clang)" /usr/bin/time >> "$out/inputs.sha256"' + "\n" + 'unset MEH_BACKEND')
File.write(b+'/record.sh',s)
s=File.read(b+'/callers.rb');anchor='arm64MachineFrameEpilogue]';raise 'caller anchor' unless s.scan(anchor).size==1
s=s.sub(anchor,'arm64MachineFrameEpilogue mehfn.text.Scanner_matchBytes mehfn.text.Tokenizer_scan mehfn.compiler.Analyzer_cloneVariable mehfn.strCmp]')
File.write(b+'/callers.rb',s)
producer=File.expand_path('../arm64-frame-exits/mehc',b)
raise 'accepted producer identity' unless Digest::SHA256.file(producer).hexdigest=='757dff6b7a1d7efc39ab2d22fa93e63d0df63d1209bace90786303d6d2d3ef51'
File.link(producer,b+'/producer/mehc')
File.write(b+'/policy',"Source main302be607. Reuse unstripped static normal-runtime/generic/O2balanced/neon producer with byte-identical validated mehc/stdlib/scripts; promotion-source-match.tsv pins all source content. No rebuild needed after documentation-only commits. Full-runtime compiler workload, own warmed dependency cache, fixed output path, one worker/shard. Reused authenticated reader/probe/controls; only four caller target names added. Fresh calibration and closing source/tool/producer/revision/status guards precede/close compiler sampling. CPU profile is separate from existing phase/kernel/tree diagnostics. No heap counts or performance claim from profile weights. Previous complete trace/XML/output working set was far below 200 MB; initial 200 MB reserve plus per-export 60 MB check enforces the unchanged 3 GB ceiling. All archived/restorable raw evidence remains retained.\n")
File.write(b+'/reused-tools.sha256',%w[read-profile.rb callers.rb controls.rb probe.c record.sh].map{|p|records.fetch(p)+'  '+old+'/'+p+"\n"}.join)
