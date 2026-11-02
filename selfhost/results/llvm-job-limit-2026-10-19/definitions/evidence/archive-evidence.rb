require 'find'
require 'fileutils'
require 'digest'
work=__dir__
out=ARGV.fetch(0)
raise 'validation and paired build evidence required' unless File.file?(work+'/validation/VALIDATED') && File.file?(work+'/compiler-pairs/DONE')
raise 'independent fifteen-pair confirmation required' unless File.file?(work+'/compiler-confirmation/DONE')
raise 'new archive staging directory required' if File.exist?(out)
FileUtils.mkdir_p(out)
allowed_extensions=%w[.sh .rb .awk .pl .md .meh .log .tsv .sha256 .txt .patch .resources .stdout .stderr .status .json .validation .version .expected]
allowed_names=%w[DONE PREPARED PROFILED VALIDATED BUILT CAPTURED READY resources stdout stderr actual expected input missing subtree zero workspace summary stage policy host revision pipeline output-policy runtime-output-policy archive-tool tool-environment source-check tool-check output-check phases.txt build.stdout build.stderr compiler.pid started-unix-ns measurement-policy]
files=[]
Find.find(work) do |path|
 rel=path.sub(work+'/', '')
 if File.directory?(path)
  if File.basename(path).match?(/\Acaches?(?:-|\z)|-cache\z/) || %w[bin objects outputs lib].include?(File.basename(path))
   Find.prune
  end
  next
 end
 next unless File.file?(path)
 name=File.basename(path)
 # Capture evidence, helper source and guards; omit compilers, linked programs,
 # object/bitcode/IR payloads and generated assembly. Their hashes stay included.
 next unless allowed_extensions.include?(File.extname(path)) || allowed_names.include?(name) || name.end_with?('-check', '-policy', '-revision', '-summary')
 raise "unexpected large evidence file: #{rel}" if File.size(path)>32*1024*1024
 target=File.join(out,rel)
 FileUtils.mkdir_p(File.dirname(target))
 FileUtils.cp(path,target)
 files << rel
end
shared=File.join(File.dirname(work),'summarise-pairs.rb')
FileUtils.cp(shared,File.join(out,'summarise-pairs.rb'))
files << 'summarise-pairs.rb'
File.write(File.join(out,'SHA256SUMS'), files.sort.map { |rel| "#{Digest::SHA256.file(File.join(out,rel)).hexdigest}  #{rel}\n" }.join)
puts "#{files.length} evidence files staged"
