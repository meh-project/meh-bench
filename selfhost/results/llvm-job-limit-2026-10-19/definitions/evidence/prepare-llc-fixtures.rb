require 'digest'
require 'json'
require 'shellwords'
base = '/tmp/meh-arm64-resume-20261019/llvm-job-limit'
fixtures = base + '/llc-fixtures'
raise 'capture absent' unless File.file?(fixtures + '/CAPTURED')
raise 'already prepared' if File.exist?(fixtures + '/PREPARED')

def hashes(path)
 File.readlines(path, chomp:true).map do |line|
  digest, file = line.split(/\s+/,2)
  raise 'invalid digest' unless digest.match?(/\A[0-9a-f]{64}\z/)
  [File.basename(file), digest]
 end.to_h
end
original = hashes(fixtures + '/originals.sha256')
copies = hashes(fixtures + '/fixtures.sha256')
raise 'source/copy digest inventory mismatch' unless original == copies && copies.length == 11
Dir.glob(fixtures + '/bitcode/*.bc').each do |path|
 raise 'fixture identity changed' unless Digest::SHA256.file(path).hexdigest == copies.fetch(File.basename(path))
end
shards = Dir.glob(fixtures + '/bitcode/*.shard-*.bc').sort_by { |p| Integer(p[/\.shard-(\d+)\.bc\z/,1]) }
raise 'expected ten shards' unless shards.length == 10 && shards.map { |p| Integer(p[/\.shard-(\d+)\.bc\z/,1]) } == (0...10).to_a
argv = Shellwords.split(File.read(fixtures + '/llc-command.txt'))
raise 'unexpected captured argv' unless argv.length == 8 && argv[1..4] == ['-filetype=obj','-O2','-relocation-model=pic','--mtriple=aarch64-apple-macos11.0'] && argv[6] == '-o'
raise 'unexpected llc tool' unless File.basename(argv[0]) == 'llc' && File.executable?(argv[0])
workspace = File.expand_path(File.read(fixtures + '/workspace').strip)
raise 'captured command not in producer workspace' unless [argv[5],argv[7]].all? { |p| File.dirname(File.expand_path(p)) == workspace }
raise 'captured input outside inventory' unless copies.key?(File.basename(argv[5]))
tool_hash = Digest::SHA256.file(argv[0]).hexdigest
raise 'tool not in recorded producer identity' unless File.readlines(base + '/profile-default/tools.sha256', chomp:true).any? { |line| line == tool_hash + '  ' + argv[0] }
source = base + '/build-formatted/llvm_jobs.meh'
raise 'producer/helper source changed' unless File.binread(source) == File.binread('/tmp/meh-llvm-job-limit-20261019/mehc/llvm_jobs.meh')
dir = fixtures + '/driver-source'
Dir.mkdir(dir)
File.write(dir + '/llvm_jobs.meh',File.binread(source))
commands = shards.map { |input| argv[0..4] + [input, '-o', 'OUTPUT/' + File.basename(input) + '.o'] }
lines = [
 '@mod mehc', '@inc os', '@dot os',
 'fn clearBuildProgress() {}', 'fn reportBuildTick() bool { ret false }',
 'fn buildProgressLabel() string { ret "" }',
 'fn diagnosticMessage(message:string) { eprintln(message) }',
 'fn main() int64', '{', '\tif len(argv) != 1 { ret 2 }'.gsub('\\t',"\t"),
 "\tcommands = new([][]string)"
]
commands.each do |args|
 literals = args[0...-1].map { |arg| JSON.generate(arg) }
 literals << 'argv[0] + ' + JSON.generate('/' + File.basename(args[-1]))
 lines << "\tappend(commands, [" + literals.join(', ') + '])'
end
lines += ["\tif !runParallelCommands(commands) { ret 1 }", "\tret 0", '}']
File.write(dir + '/main.meh',lines.join("\n") + "\n")
File.write(fixtures + '/commands.json',JSON.pretty_generate(commands) + "\n")
files = [argv[0], source, __FILE__, fixtures + '/commands.json', *Dir.glob(dir + '/*')]
File.write(fixtures + '/preparation-tools.sha256',files.map { |p| Digest::SHA256.file(p).hexdigest + '  ' + p }.join("\n") + "\n")
File.write(fixtures + '/PREPARED',"Ten complete producer shards, original/copy hashes, exact no-space argv, LLVM tool and helper source validated. Driver not compiled yet; full profile must finish before benchmark preparation.\n")
puts 'Ten LLVM shards and exact captured codegen flags validated; driver source prepared'
