#!/usr/bin/env bash
set -euo pipefail
compiler=${1:?compiler path required}
stdlib=${2:?standard library path required}
case "$(uname -s):$(uname -m)" in Darwin:arm64|Darwin:aarch64) ;; *) exit 0 ;; esac
root=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/meh-integer-shifts.XXXXXX")
cleanup() {
	status=$?
	if ((status == 0)); then rm -rf "$work"; else echo "integer shift artefacts: $work" >&2; fi
}
trap cleanup EXIT
timeout_bin=$(command -v gtimeout || command -v timeout)
objdump=$(sh "$root/scripts/llvm-tool.sh" llvm-objdump)
unset MEH_RUNTIME MEH_RUNTIME_LIB MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_LEAK MEH_CORO_STATS
export MEH_CACHE_DIR="$work/cache"
# Ruby's arbitrary-precision shifts provide the independent fixed-width model.
ruby > "$work/main.meh" <<'RUBY'
mask=(1<<64)-1
values=[0,1,2,63,127,(1<<63)-1,1<<63,(1<<63)+1,mask,0x123456789abcdef0,0xfedcba9876543210]
64.times do |count|
 rhs=[count.to_s,"uint(#{count})","uint64(#{count})","int64(#{count})"][count%4]
 signed_rhs=[count.to_s,"int(#{count})","int64(#{count})","(#{count})"][count%4]
 puts "fn signedRight#{count}(value:int64) int64 { ret value >> #{signed_rhs} }"
 puts "fn unsignedRight#{count}(value:uint64) uint64 { ret value >> #{rhs} }"
 puts "fn signedLeft#{count}(value:int64) int64 { ret value << #{signed_rhs} }"
 puts "fn unsignedLeft#{count}(value:uint64) uint64 { ret value << #{rhs} }"
end
puts <<'MEH'
mut ShiftEffects:int64 = 0
fn effectValue() uint64 { ShiftEffects += 1; ret uint64(0x8000000000000001) }
fn effectCount(value:int64) int64 { ShiftEffects += 1; ret value + 1 }
fn zeroShift() uint64 { ret effectValue() >> 0 }
fn castZeroShift() uint64 { ret effectValue() >> uint64(0) }
fn callShift() uint64 { ret effectValue() << uint(3) }
fn nestedCount(value:uint64) uint64 { ret value >> uint(int64(17)) }
fn shadowShift(value:uint64) uint64
{
	uint = effectCount
	ret value >> uint(3)
}
fn narrowCount(value:uint64) uint64 { ret value >> uint8(257) }
fn variableShift(value:uint64, count:int64) uint64 { ret value >> count }
fn main()
{
MEH
64.times do |count|
 values.each do |value|
  signed=value<(1<<63) ? value:value-(1<<64)
  [['signedRight',signed>>count],['unsignedRight',value>>count],['signedLeft',value<<count],['unsignedLeft',value<<count]].each do |name,result|
   argument="uint64(0x#{value.to_s(16)})"
   argument="int64(#{argument})" if name.start_with?('signed')
   puts "\tif uint64(#{name}#{count}(#{argument})) != uint64(0x#{(result&mask).to_s(16)}) { eprintln(\"#{name} #{count} value #{value}\"); exit(1) }"
  end
 end
end
puts <<'MEH'
	if zeroShift() != uint64(0x8000000000000001) or ShiftEffects != 1 { exit(2) }
	if castZeroShift() != uint64(0x8000000000000001) or ShiftEffects != 2 { exit(3) }
	if callShift() != uint64(8) or ShiftEffects != 3 { exit(4) }
	if shadowShift(uint64(256)) != uint64(16) or ShiftEffects != 4 { exit(5) }
	if narrowCount(uint64(128)) != uint64(64) { exit(5) }
	if variableShift(uint64(0x8000000000000000), 63) != uint64(1) { exit(6) }
	if nestedCount(uint64(4294967296)) != uint64(32768) { exit(7) }
	println("integer shifts: 2816 reference cases and operand effects passed")
}
MEH
RUBY
build() {
	local output=$1
	shift
	if ! "$timeout_bin" -k 5 240 "$compiler" build "$work/main.meh" --stdlib "$stdlib" \
		--runtime full --static-runtime --static-stdlib -O2 --force -o "$work/$output" "$@" > "$work/$output.build.log" 2>&1; then
		cat "$work/$output.build.log" >&2; exit 1
	fi
}
for pipeline in stack locals neon llvm; do
	backend=''; selected=$pipeline
	if [[ $pipeline == llvm ]]; then backend=llvm; selected=neon; fi
	MEH_BACKEND=$backend MEH_ARM64_PIPELINE=$selected build "$pipeline"
	MEH_LEAK=1 "$timeout_bin" -k 5 30 "$work/$pipeline" > "$work/$pipeline.stdout" 2> "$work/$pipeline.stderr"
	printf 'integer shifts: 2816 reference cases and operand effects passed\n' | cmp - "$work/$pipeline.stdout"
	printf 'meh leak report: 0 object(s) never freed (0 bytes total)\n' | cmp - "$work/$pipeline.stderr"
done
MEH_ARM64_PIPELINE=neon MEH_BACKEND_OBJECT_ONLY=1 build ordinary.o
MEH_ARM64_PIPELINE=neon MEH_BACKEND_OBJECT_ONLY=1 build checked.o --sanitize=undefined
"$objdump" -dr "$work/ordinary.o" > "$work/ordinary.disassembly"
"$objdump" -dr "$work/checked.o" > "$work/checked.disassembly"
ruby - "$work/ordinary.disassembly" "$work/checked.disassembly" <<'RUBY'
s=File.read(ARGV[0])
def body(s,name)
 start=s.index(/^[0-9a-f]+ <_#{name}>:/); abort "missing #{name}" unless start
 tail=s[start..-1]; finish=tail.index(/\n[0-9a-f]+ <_/)
 finish ? tail[0...finish]:tail
end
{'signedRight17'=>'asr','unsignedRight17'=>'lsr','signedLeft17'=>'lsl','unsignedLeft17'=>'lsl','nestedCount'=>'lsr'}.each do |name,op|
 abort "missing immediate #{name}" unless body(s,name).match?(/\b#{op}\s+x0, x0, #(?:0x11|17)\b/)
end
abort 'dynamic shift was replaced' unless body(s,'variableShift').match?(/\blsr\s+x0, x9, x0\b/)
abort 'shadowed cast call was removed' unless body(s,'shadowShift').match?(/\bblr\b/)
checked=File.read(ARGV[1])
abort 'checked shift changed path' unless body(checked,'unsignedRight17').match?(/\blsr\s+x0, x9, x0\b/)
RUBY
echo 'integer shift correctness and instruction checks passed'
