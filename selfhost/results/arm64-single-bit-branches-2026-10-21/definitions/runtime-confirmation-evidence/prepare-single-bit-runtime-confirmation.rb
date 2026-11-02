require 'csv'
require 'digest'
require 'fileutils'
require 'open3'
base = '/tmp/meh-arm64-resume-20261020/bloat-review'
root = '/Users/orb/src/meh'
work = "#{base}/single-bit-branches"
source = "#{work}/programmes"
out = "#{work}/runtime-confirmation"
raise 'completed original cohort required' unless File.file?("#{work}/PROGRAMMES_MEASURED")
raise 'output already exists' if File.exist?(out)
harness = File.read("#{root}/bench/darwin-arm64/performance/run.sh")
script_dir = harness.lines.select { |line| line.start_with?('script_dir=') }
root_line = harness.lines.select { |line| line.start_with?('root=') }
raise 'unexpected harness root schema' unless script_dir.size == 1 && root_line.size == 1
harness.sub!(script_dir[0], 'script_dir="' + root + '/bench/darwin-arm64/performance"' + "\n")
harness.sub!(root_line[0], 'root="' + root + '"' + "\n")
anchor = " ]] || fail 'invalid prepared backend sequence'"
raise 'unexpected backend-sequence guard' unless harness.scan(anchor).size == 1
selector = '$' + '{backends[*]}'
harness.sub!(anchor, " || #{selector} == 'baseline-direct darwin-arm64'" + anchor)
summary = File.read('/tmp/meh-arm64-resume-20261019/summarise-pairs.rb')
old_labels = 'labels = %w[baseline-direct darwin-arm64 llvm]'
raise 'unexpected runtime labels' unless summary.scan(old_labels).size == 1
summary.sub!(old_labels, 'labels = %w[baseline-direct darwin-arm64]')
old_llvm = "kind == 'runtime' ? median(groups.fetch('llvm')"
raise 'unexpected LLVM summary clause' unless summary.scan(old_llvm).size == 1
summary.sub!(old_llvm, "kind == 'runtime' && groups.key?('llvm') ? median(groups.fetch('llvm')")
# Validate recorded source/producer/fixture/programme identities before reuse.
checks={}
%w[compiler fixtures prepared-inputs programs source-files].each do |manifest|
 stdout,stderr,status=Open3.capture3('shasum','-a','256','-c',source+'/'+manifest+'.sha256',chdir:root)
 unless status.success?
  File.write(base+'/single-bit-runtime-reuse-preflight-failure.log',manifest+"\n"+stdout+stderr)
  raise "original input identity failed before reuse: #{manifest}"
 end
 checks[manifest]=stdout+stderr
end
FileUtils.mkdir_p(out)
checks.each{|name,log|File.write(out+'/reuse-preflight-'+name+'-check',log)}
File.write("#{out}/run-confirmation.sh", harness)
File.write("#{out}/summarise-confirmation.rb", summary)
FileUtils.cp("#{root}/bench/darwin-arm64/performance/run.sh", "#{out}/original-run.sh")
FileUtils.cp('/tmp/meh-arm64-resume-20261019/summarise-pairs.rb', "#{out}/original-summary.rb")
metadata = %w[fixtures.txt cpus.tsv pipelines.tsv host.txt compiler-path.txt stdlib-path.txt compiler.sha256 source-revision.txt source-status.txt source.patch source-patch.sha256 source-files.sha256 fixtures.sha256]
metadata.each { |name| FileUtils.cp("#{source}/#{name}", "#{out}/#{name}") }
# A new measurement cohort records its current metadata revision while retaining
# the original compiled-image provenance. Permit only proven source equivalence.
original_revision=File.read(source+'/source-revision.txt').strip
current_revision,stderr,status=Open3.capture3('git','-C',root,'rev-parse','HEAD')
raise "cannot read current revision: #{stderr}" unless status.success?
current_revision=current_revision.strip
_,stderr,status=Open3.capture3('git','-C',root,'merge-base','--is-ancestor',original_revision,current_revision)
raise "original revision is not an ancestor: #{stderr}" unless status.success?
scope=%w[mehc stdlib scripts mehkfile bench/darwin-arm64/performance]
difference,stderr,status=Open3.capture3('git','-C',root,'diff','--exit-code','--no-ext-diff',original_revision,current_revision,'--',*scope)
raise "compiler/build/fixture source changed since preparation: #{difference}#{stderr}" unless status.success? && difference.empty?
current_status,stderr,status=Open3.capture3('git','-C',root,'status','--short','--untracked-files=all')
raise "cannot read source status: #{stderr}" unless status.success?
raise 'working-tree inventory changed since preparation' unless current_status==File.read(source+'/source-status.txt')
FileUtils.cp(source+'/source-revision.txt',out+'/original-source-revision.txt')
File.write(out+'/source-revision.txt',current_revision+"\n")
File.write(out+'/revision-reuse-policy',"Original compiled-image source revision #{original_revision}; current measurement metadata revision #{current_revision}. Original revision is an ancestor; tracked compiler, stdlib, build scripts, mehkfile and performance inputs have no diff. All five original content/producer/fixture/programme manifests pass before reuse; working-tree inventory matches. Preserve original revision separately; keep the runner's current-revision guard unchanged.\n")

FileUtils.cp_r("#{source}/inputs", out)
backends = %w[baseline-direct darwin-arm64]
File.write("#{out}/backends.txt", backends.join("\n") + "\n")
original_fixtures = File.readlines("#{out}/fixtures.txt", chomp: true)
raise 'original fixture inventory differs' unless original_fixtures.size == 13 && original_fixtures.uniq.size == 13
observations = CSV.read("#{work}/programme-paired-summary.tsv", headers: true, col_sep: "\t")
positive = observations.select { |row| Float(row.fetch('paired_p025_pct')) > 0 }.map { |row| row.fetch('fixture') }.sort
raise 'unexpected positive-interval inventory' unless positive == ['numeric_arrays']
FileUtils.cp("#{out}/fixtures.txt", "#{out}/original-fixtures.txt")
File.write("#{out}/fixtures.txt", "numeric_arrays\n")
fixtures = File.readlines("#{out}/fixtures.txt", chomp: true)
raise 'expected numeric_arrays only' unless fixtures == ['numeric_arrays']
copied = []
fixtures.product(backends).each do |fixture, backend|
 old_file = "#{source}/builds/#{fixture}/#{backend}/program"
 new_dir = "#{out}/builds/#{fixture}/#{backend}"
 FileUtils.mkdir_p(new_dir)
 new_file = "#{new_dir}/program"
 FileUtils.cp(old_file, new_file)
 FileUtils.chmod(File.stat(old_file).mode & 0777, new_file)
 digest = Digest::SHA256.file(old_file).hexdigest
 raise 'copied programme differs' unless Digest::SHA256.file(new_file).hexdigest == digest
 copied << [fixture, backend, digest, old_file, new_file]
end
CSV.open("#{out}/reused-images.tsv", 'w', col_sep: "\t") do |csv|
 csv << %w[fixture backend sha256 original copy]
 copied.each { |row| csv << row }
end
File.write("#{out}/programs.sha256", copied.map { |row| "#{row[2]}  #{row[4]}\n" }.join)
prepared_names = %w[fixtures.txt original-fixtures.txt backends.txt cpus.tsv pipelines.tsv host.txt source-revision.txt original-source-revision.txt revision-reuse-policy]
prepared_files = prepared_names.map { |name| "#{out}/#{name}" } + Dir.glob("#{out}/inputs/*").sort
File.write("#{out}/prepared-inputs.sha256", prepared_files.map { |file| "#{Digest::SHA256.file(file).hexdigest}  #{file}\n" }.join)
rows = CSV.read("#{source}/prepare.tsv", headers: true, col_sep: "\t")
selected = rows.select { |row| backends.include?(row.fetch('backend')) && fixtures.include?(row.fetch('fixture')) }
raise 'expected two reused preparation rows' unless selected.size == 2
CSV.open("#{out}/prepare.tsv", 'w', col_sep: "\t") do |csv|
 csv << rows.headers
 selected.each { |row| csv << row.fields }
end
File.write("#{out}/READY", "reused validated images; no compilation; original cohort #{source}\n")
File.write("#{out}/policy", "Only numeric_arrays (the positive-interval workload), predecessor/current direct images reused byte-for-byte from the completed three-role cohort. Original LLVM references remain preserved separately. Fifteen alternating pairs via the existing two-entry rotation, twenty executions per sample, warm launch validation before timing. No compiler invocation, physical cache flush or concurrent test/profile. The private runner changes only its source-root binding and allowed direct-only backend sequence; sampling, status/output checks and medians remain unchanged. The private paired summariser only permits two runtime labels and reports LLVM unavailable. Raw original and adapted helpers are retained. Do not pool this confirmation with the original seven-sample/twenty-execution cohort.\n")
FileUtils.cp(__FILE__, out)
puts "Prepared #{copied.size} identical image copies, original source/producer guards and private direct-pair runner"
