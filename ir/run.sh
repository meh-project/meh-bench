#!/usr/bin/env bash
_bench_checkout="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
. "$_bench_checkout/paths.sh"
ROOT=$MEH_COMPILER_ROOT
root=$MEH_COMPILER_ROOT
# IR bench: builds every supported program three ways and compares output.
#
#   direct:   meh build <file.meh>
#   mehc ir:  mehc emit-ir <file.meh> -o program.ll; llc -filetype=obj; clang++ + runtime
#   mehc build: mehc build <file.meh> -o program --force (mehc drives llc + link)
#
# This is the Meh-written codegen's milestone: mehc emits LLVM IR text for the
# supported subset and the result runs against the same C++ runtime the C++
# compiler links. Programs needing control flow, classes, containers or
# generics are not yet supported and are not listed here; the corpus grows as
# the emitter does.
set -uo pipefail

DIR="$(cd "$(dirname "$0")" && pwd)"
MEH="${MEH:-mehc}"
MEHC="${MEHC:-mehc}"
. "$MEH_BENCH_ROOT/compiler.sh"
export MEH_RUNTIME="$MEH_BOOTSTRAP_ROOT/v0/runtime/meh_runtime.cpp"

# The ambient LLVM, same as the compiler build uses: the MEH_LLVM_PREFIX
# clang (e.g. the versioned /usr/lib/llvm-N packages), then Homebrew.
LLC=""
CXX_AMBIENT=""
# Scan /usr/lib for a versioned Debian/Ubuntu LLVM install as well.
for candidate in "${MEH_LLVM_PREFIX:-}/bin/llc" /usr/lib/llvm-*/bin/llc /opt/homebrew/opt/llvm/bin/llc /usr/local/opt/llvm/bin/llc; do
	if [ -n "$candidate" ] && [ -x "$candidate" ]; then LLC="$candidate"; break; fi
done
for candidate in "${MEH_LLVM_PREFIX:-}/bin/clang++" /usr/lib/llvm-*/bin/clang++ /opt/homebrew/opt/llvm/bin/clang++ /usr/local/opt/llvm/bin/clang++; do
	if [ -n "$candidate" ] && [ -x "$candidate" ]; then CXX_AMBIENT="$candidate"; break; fi
done
CXX="${CXX:-${CXX_AMBIENT:-clang++}}"
[ -n "$LLC" ] || { echo "error: llc not found" >&2; exit 1; }

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

for compiler in MEH MEHC; do
	value="${!compiler}"
	if [ ! -x "$value" ]; then
		path_value="$(command -v "$value" 2>/dev/null || true)"
		[ -n "$path_value" ] && printf -v "$compiler" '%s' "$path_value"
	fi
	[ -x "${!compiler}" ] || { echo "error: mehc not found on PATH (set $compiler to an executable)" >&2; exit 1; }
done
bench_report_compiler "stage1" "$MEH"
bench_report_compiler "mehc" "$MEHC"

# The mehc under test is built by the C++ seed into the temp dir, never into
# the source tree: mehc/mehc is the self-hosted working compiler and must survive.
mehc_seed="$TMP/mehc"
"$MEH" build "$ROOT/mehc/" -o "$mehc_seed" --force >/dev/null 2>&1 \
	|| { echo "error: building mehc failed" >&2; exit 1; }
"$CXX" -O2 -fno-omit-frame-pointer -c "$MEH_BOOTSTRAP_ROOT/v0/runtime/meh_runtime.cpp" -o "$TMP/runtime.o" 2>/dev/null \
	|| { echo "error: compiling the runtime failed" >&2; exit 1; }

# emit-ir contains declarations for the target-specific context and syscall
# ABI, but it cannot carry assembly sources in the textual IR. Link the same
# host assembly modules that a normal mehc build selects.
host_os="$(uname -s | tr '[:upper:]' '[:lower:]')"
host_arch="$(uname -m)"
link_gc=()
if [ "$host_os" = "darwin" ]; then
	link_gc=(-Wl,-dead_strip)
else
	link_gc=(-Wl,--gc-sections)
fi
asm_objects=()
for asm_name in \
	"context_${host_os}_${host_arch}.s" \
	"syscall_${host_os}_${host_arch}.s" \
	"bridge_alias_${host_os}_${host_arch}.s" \
	"crc32_available_${host_os}_${host_arch}.s" \
	"crc32_native_${host_os}_${host_arch}.s" \
	"crc32_update_${host_os}_${host_arch}.s" \
	"profile_${host_os}_${host_arch}.s"; do
	asm_path="$ROOT/stdlib/runtime/asm/$asm_name"
	[ -f "$asm_path" ] || { echo "error: runtime assembly not found: $asm_name" >&2; exit 1; }
	asm_object="$TMP/${asm_name%.s}.o"
	"$CXX" -c "$asm_path" -o "$asm_object" 2>/dev/null \
		|| { echo "error: compiling runtime assembly failed: $asm_name" >&2; exit 1; }
	asm_objects+=("$asm_object")
done

# The supported corpus: synthetic straight-line cases plus the examples the
# emitter currently handles. The list grows as the codegen covers more of the
# language.
printf '%s\n' \
	"$DIR/cases/arithmetic.meh" \
	"$DIR/cases/fmt_args.meh" \
	"$DIR/cases/string_arg.meh" \
	"$DIR/cases/string_fn.meh" \
	"$DIR/cases/narrow_container.meh" \
	"$ROOT/examples/basics/enums.meh" \
	"$ROOT/examples/basics/errors.meh" \
	"$ROOT/examples/basics/floats.meh" \
	"$ROOT/examples/basics/format.meh" \
	"$ROOT/examples/basics/functions.meh" \
	"$ROOT/examples/basics/hello.meh" \
	"$ROOT/examples/basics/logic.meh" \
	"$ROOT/examples/basics/loops.meh" \
	"$ROOT/examples/basics/multireturn.meh" \
	"$ROOT/examples/basics/range.meh" \
	"$ROOT/examples/basics/scoping.meh" \
	"$ROOT/examples/basics/string_append.meh" \
	"$ROOT/examples/basics/string_grow.meh" \
	"$ROOT/examples/basics/strings.meh" \
	"$ROOT/examples/build/extern_types.meh" \
	"$ROOT/examples/build/extern.meh" \
	"$ROOT/examples/build/extern_string.meh" \
	"$ROOT/examples/io/files.meh" \
	"$ROOT/examples/memory/pool_large_alloc.meh" \
	"$ROOT/examples/memory/pool_loop_concat.meh" \
	"$ROOT/examples/memory/pool.meh" \
	"$ROOT/examples/memory/weak.meh" \
	"$ROOT/examples/projects/specproj/main.meh" \
	"$ROOT/examples/types/bitwise.meh" \
	"$ROOT/examples/types/class.meh" \
	"$ROOT/examples/types/lists.meh" \
	"$ROOT/examples/types/maps.meh" \
	"$ROOT/examples/types/sets.meh" \
	"$ROOT/examples/types/interfaces.meh" \
	"$ROOT/examples/types/append.meh" \
	"$ROOT/examples/types/match.meh" \
	"$ROOT/examples/types/struct_values.meh" \
	"$ROOT/examples/types/unions.meh" \
	"$ROOT/examples/types/generics.meh" \
	"$ROOT/examples/types/extend.meh" \
	"$ROOT/examples/types/collection_types.meh" \
	"$ROOT/examples/types/results.meh" \
	"$DIR/cases/closures.meh" \
	"$DIR/cases/argv.meh" \
	"$ROOT/examples/concurrency/channels.meh" \
	"$ROOT/examples/concurrency/chanfree.meh" \
	"$ROOT/examples/concurrency/channel_close.meh" \
	"$ROOT/examples/concurrency/coroutines.meh" \
	"$ROOT/examples/concurrency/mutex.meh" \
	"$ROOT/examples/concurrency/select.meh" \
	"$ROOT/examples/concurrency/waitgroup.meh" >"$TMP/corpus"

pass=0
fail=0
skipcount=0
total=0
failures=""
while IFS= read -r file; do
	# Only include programs that build directly and run deterministically.
	"$MEH" build "$file" -o "$TMP/direct" --force >/dev/null 2>&1
	if [ ! -x "$TMP/direct" ]; then continue; fi
	case "$file" in
		*formatting.meh|*system.meh|*buildblock.meh|*server_*|*http_*|*coroutine_stress*|*progress.meh|*stack_depth.meh|*channel_loop_stress.meh|*waitgroup.meh|*mutex_defer.meh|*coroutines.meh|*interop/cinterop.meh) continue ;;
	esac
	total=$((total + 1))
	# The emit-ir stage: mehc writes the IR text, llc lowers it, and the object
	# links against the same C++ runtime the compiler uses.
	"$mehc_seed" emit-ir "$file" -o "$TMP/program.ll" --force 2>/dev/null || { fail=$((fail + 1)); failures="$failures
  $file (emit-ir)"; continue; }
	"$LLC" -filetype=obj -relocation-model=pic "$TMP/program.ll" -o "$TMP/program.o" 2>/dev/null || { fail=$((fail + 1)); failures="$failures
  $file (llc)"; continue; }
	"$CXX" "$TMP/program.o" "$TMP/runtime.o" "${asm_objects[@]}" "${link_gc[@]}" -o "$TMP/irbin" -lpthread 2>/dev/null || { fail=$((fail + 1)); failures="$failures
  $file (link)"; continue; }
	( cd "$(dirname "$file")" && timeout 10 "$TMP/irbin" >"$TMP/out1" 2>&1 ); rc1=$?
	( cd "$(dirname "$file")" && timeout 10 "$TMP/direct" >"$TMP/out2" 2>&1 ); rc2=$?
	if [ $rc1 -eq $rc2 ] && cmp -s "$TMP/out1" "$TMP/out2"; then
		pass=$((pass + 1))
	else
		fail=$((fail + 1))
		failures="$failures
  $file (output or exit $rc1 vs $rc2)"
	fi
	# The end-to-end driver: mehc build drives llc and the runtime link itself,
	# so the built program must match a direct build too.
	"$mehc_seed" build "$file" -o "$TMP/mehcbin" --force >/dev/null 2>&1 || { fail=$((fail + 1)); failures="$failures
  $file (mehc build)"; continue; }
	( cd "$(dirname "$file")" && timeout 10 "$TMP/mehcbin" >"$TMP/out3" 2>&1 ); rc3=$?
	if [ $rc3 -eq $rc2 ] && cmp -s "$TMP/out3" "$TMP/out2"; then
		pass=$((pass + 1))
	else
		fail=$((fail + 1))
		failures="$failures
  $file (mehc build output or exit $rc3 vs $rc2)"
	fi
done <"$TMP/corpus"

echo "ir: $pass matched, $fail diverged ($total tested)"
if [ $fail -gt 0 ]; then
	printf '%s\n' "$failures"
	exit 1
fi
