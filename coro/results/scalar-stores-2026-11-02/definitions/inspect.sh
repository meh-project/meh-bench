#!/usr/bin/env bash
set -euo pipefail
work="$PWD/.bench-work/coro-scalar-stores"
objdump=$(sh scripts/llvm-tool.sh llvm-objdump)
for variant in control candidate; do
 "$objdump" -d --no-show-raw-insn "$work/bin/$variant-pingpong" > "$work/$variant.dis"
done
ruby - "$work" <<'RUBY'
work=ARGV[0]
def functions(path)
 result={}; name=nil
 File.foreach(path) do |line|
  if line =~ /^[0-9a-f]+ <([^>]+)>:/
   name=$1; result[name]=[]
  elsif name && line =~ /^\s*[0-9a-f]+:\s+(.+)$/
   result[name] << $1.gsub(/0x[0-9a-f]+/, 'ADDRESS')
  end
 end
 result
end
control=functions("#{work}/control.dis"); candidate=functions("#{work}/candidate.dis")
File.open("#{work}/codegen.tsv", 'w') do |out|
 out.puts "function\tcontrol_instructions\tcandidate_instructions\tdelta"
 control.each do |name, code|
  next unless candidate[name] && name.start_with?('_mehfn.') && code != candidate[name]
  out.puts [name,code.length,candidate[name].length,candidate[name].length-code.length].join("\t")
 end
end
puts File.read("#{work}/codegen.tsv")
RUBY
