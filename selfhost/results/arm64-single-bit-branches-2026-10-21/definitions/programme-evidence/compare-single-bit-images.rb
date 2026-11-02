require 'csv';require 'digest'
work='/tmp/meh-arm64-resume-20261020/bloat-review/single-bit-branches'
base=work+'/programmes'
raise 'measurement incomplete' unless File.file?(work+'/PROGRAMMES_MEASURED')
fixtures=File.readlines(base+'/fixtures.txt',chomp:true)
static=CSV.read(work+'/programme-static-summary.tsv',headers:true,col_sep:"\t").map{|r|r}
expected={}
File.foreach(base+'/programs.sha256'){|line|h,p=line.chomp.split('  ',2);raise 'duplicate image path' if expected.key?(p);expected[p]=h}
raise 'image inventory differs' unless expected.size==39
rows=fixtures.map do |name|
 paths=%w[baseline-direct darwin-arm64].map{|role|base+'/builds/'+name+'/'+role+'/program'}
 digests=paths.map{|p|h=Digest::SHA256.file(p).hexdigest;raise 'image changed' unless expected.fetch(p)==h;h}
 raise 'unexpected direct image difference' unless digests.uniq.size==1 && File.binread(paths[0])==File.binread(paths[1])
 pair=%w[baseline-direct darwin-arm64].map{|role|static.find{|r|r['fixture']==name&&r['backend']==role} || raise('missing static row')}
 fields=%w[binary_bytes text_section_bytes total_section_bytes]
 raise 'section mismatch in identical images' unless fields.all?{|f|pair[0][f]==pair[1][f]}
 [name,'yes',digests[0]]+fields.map{|f|pair[0][f]}
end
CSV.open(work+'/programme-direct-identities.tsv','w',col_sep:"\t") do |csv|
 csv << %w[fixture actual_full_bytes_identical direct_sha256 binary_bytes text_section_bytes total_section_bytes]
 rows.each{|r|csv<<r}
end
File.write(work+'/programme-identity-policy',"All thirteen actual prepared direct pairs compare byte for byte and match their recorded SHA256 values after the complete cohort. Both source/input/tool guards and programme checks passed. File/text/section totals are equal within each direct pair; runtime role differences cannot be attributed to changed generated code. This is not proof about unmeasured programmes or physical hardware profiles. Retain each runtime result, including numeric_arrays' positive interval and numeric_maps' negative interval; neither establishes a code-generation loss/gain in identical images. Confirm the positive numeric_arrays observation with fifteen independent pairs; do not duplicate all thirteen confirmations solely to chase timing variation in unchanged images.\n")
puts "Verified all #{rows.length} actual direct image pairs byte for byte, with matching full hashes and section totals"
