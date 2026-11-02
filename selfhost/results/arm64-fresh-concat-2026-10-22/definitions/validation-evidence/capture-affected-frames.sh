#!/usr/bin/env bash
set -euo pipefail
base=/Users/orb/src/meh/.bench-work/evidence/arm64-fresh-concat
tool=/opt/homebrew/opt/llvm/bin/llvm-objdump
shasum -a 256 "$base/capture-affected-frames.sh" "$tool" "$base/compiler-pairs/builders/baseline" "$base/compiler-pairs/builders/candidate" > "$base/memory/affected-frame-inputs.sha256"
for role in baseline candidate; do
 symbols=_arm64ExprValue
 [[ $role != candidate ]] || symbols=$symbols,_arm64FreshStringConcat
 "$tool" --no-show-raw-insn --disassemble-symbols="$symbols" "$base/compiler-pairs/builders/$role" > "$base/memory/$role/affected-entry-frames.asm"
done
ruby - "$base" <<'RUBY'
require 'csv'
b=ARGV[0]
CSV.open(b+'/memory/affected-frames.tsv','w',col_sep:"\t") do |csv|
 csv << %w[role function entry_frame_bytes]
 %w[baseline candidate].each do |role|
  text=File.read(b+'/memory/'+role+'/affected-entry-frames.asm')
  names=['arm64ExprValue']; names << 'arm64FreshStringConcat' if role=='candidate'
  names.each do |name|
   block=text.split(/<_#{name}>:\n/,2).fetch(1)
   total=0
   block.lines.each do |line|
    m=line.match(/\bsub\s+sp, sp, #(0x[0-9a-f]+)(?:, lsl #(\d+))?/)
    break unless m
    total+=Integer(m[1]) << (m[2] ? Integer(m[2]) : 0)
   end
   raise 'missing frame '+name unless total>0
   csv << [role,name,total]
  end
 end
end
RUBY
shasum -a 256 -c "$base/memory/affected-frame-inputs.sha256" > "$base/memory/affected-frame-inputs-after"
