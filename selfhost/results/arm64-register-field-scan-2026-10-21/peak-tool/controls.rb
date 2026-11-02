require 'csv'
require 'digest'
require 'fileutils'
source=File.expand_path(__dir__)
base=File.join(source,'controls-v2')
raise 'controls output already exists' if File.exist?(base)
FileUtils.mkdir(base)
exe=File.join(source,'observe')
inputs=[__FILE__,File.join(source,'observe.c'),exe]
identities=inputs.to_h{|p|[p,Digest::SHA256.file(p).hexdigest]}
File.write(File.join(base,'control-inputs.sha256'),identities.map{|p,h|"#{h}  #{p}\n"}.join)
results={}
[['zero',0,0,0],['pulse',64*1024*1024,0,0],['child',0,128*1024*1024,0],['status',0,0,23]].each do |name,size,child_size,status|
 summary=File.join(base,"control-#{name}.tsv")
 raw=File.join(base,"control-#{name}.raw.tsv")
 log=File.join(base,"control-#{name}.log")
 system(exe,summary,raw,'--',exe,'--control',size.to_s,child_size.to_s,status.to_s,out:log,err:[:child,:out])
 raise "control #{name} exit #{$?.exitstatus}: #{File.read(log)}" unless $?.exitstatus==status
 rows=CSV.read(summary,headers:true,col_sep:"\t")
 raise 'summary shape' unless rows.size==1
 r=rows.first.to_h.transform_values{|v|Integer(v)}
 raise 'wrong child status' unless r.fetch('exit_status')==status
 raise 'insufficient samples' unless r.fetch('samples')>=10
 self_peak=Integer(File.read(log)[/^self_peak_rss_bytes=(\d+)$/,1]||raise('missing independent self peak'))
 raise 'peak mismatch' unless (r.fetch('kernel_peak_rss_bytes')-self_peak).abs<=1024*1024
 samples=CSV.read(raw,headers:true,col_sep:"\t")
 raise 'raw sample count' unless samples.size==r.fetch('samples')
 raise 'peak regression' unless samples.each_cons(2).all?{|a,b|Integer(b['root_kernel_peak_rss_bytes'])>=Integer(a['root_kernel_peak_rss_bytes'])}
 raise 'footprint missing' unless r.fetch('kernel_peak_footprint_bytes')>0
 results[name]=r
end
raise 'missed transient allocation' unless results['pulse']['kernel_peak_rss_bytes']-results['zero']['kernel_peak_rss_bytes']>=60*1024*1024
raise 'included child peak in root' unless results['child']['kernel_peak_rss_bytes']-results['zero']['kernel_peak_rss_bytes']<8*1024*1024
# Guarded regions left mapped at exit exercise the task/POSIX teardown race.
teardown=[]
20.times do |i|
 summary=File.join(base,"teardown-#{i}.tsv")
 raw=File.join(base,"teardown-#{i}.raw.tsv")
 log=File.join(base,"teardown-#{i}.log")
 raise "teardown #{i} failed" unless system(exe,summary,raw,'--',exe,'--teardown-control',out:log,err:[:child,:out])
 row=CSV.read(summary,headers:true,col_sep:"\t").first.to_h.transform_values{|v|Integer(v)}
 own=Integer(File.read(log)[/^self_peak_rss_bytes=(\d+)$/,1]||raise('missing teardown self peak'))
 raise 'teardown peak mismatch' unless (row.fetch('kernel_peak_rss_bytes')-own).abs<=1024*1024
 raise 'teardown status/samples' unless row.fetch('exit_status')==0 && row.fetch('samples')>0
 teardown << row
end
File.write(File.join(base,'teardown-summary.tsv'),"case\tkernel_peak_rss_bytes\tend_query_retries\n"+teardown.each_with_index.map{|r,i|[i,r.fetch('kernel_peak_rss_bytes'),r.fetch('end_query_retries')].join("\t")}.join("\n")+"\n")

# Startup and malformed-command failures must not manufacture valid summaries.
{'missing-command'=>[File.join(base,'missing.tsv'),File.join(base,'missing.raw.tsv'),'--',File.join(base,'does-not-exist')], 'arguments'=>[]}.each do |name,args|
 system(exe,*args,out:File.join(base,"#{name}.log"),err:[:child,:out])
 raise "accepted invalid #{name}" if $?.success?
end
identities.each{|p,h|raise "changed input #{p}" unless Digest::SHA256.file(p).hexdigest==h}
File.write(File.join(base,'controls-summary.tsv'),"control\tkernel_peak_rss_bytes\tsampled_peak_rss_bytes\tkernel_peak_footprint_bytes\twait4_peak_rss_bytes\texit_status\n"+results.map{|n,r|[n,*%w[kernel_peak_rss_bytes sampled_peak_rss_bytes kernel_peak_footprint_bytes wait4_peak_rss_bytes exit_status].map{|k|r.fetch(k)}].join("\t")}.join("\n")+"\n")
File.write(File.join(base,'CONTROLS'),"Kernel peak observer matches independent self task-info peaks, retains freed 64 MiB pulse peak, excludes 128 MiB child allocation, preserves status23, passes twenty mapped-region teardown controls and rejects malformed/missing commands. Source/tool/driver closing identities pass.\n")
puts File.read(File.join(base,'CONTROLS'))
puts File.read(File.join(base,'controls-summary.tsv'))
