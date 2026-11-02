#!/usr/bin/env bash
set -euo pipefail
main=/Users/orb/src/meh
root=$main/.bench-work/worktrees/arm64-fresh-concat
base=$main/.bench-work/evidence/arm64-fresh-concat
role=$1
producer=$2
[[ $role == baseline || $role == candidate || $role == optimised ]] || exit 1
(( $(du -sk "$main/.bench-work" | awk '{print $1}') * 1024 + 65000000 < 3000000000 )) || exit 1
export TMPDIR=$base/tmp MEHPROCS=1 MEH_LLVM_SHARDS=1 MEH_ARM64_PIPELINE=neon MEH_CACHE_DIR=$base/test-cache
unset MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_RUNTIME MEH_RUNTIME_LIB MEH_PROFILE MEH_PROFILE_OUTPUT MEH_TRACE_PHASES MEH_TRACE_METRICS MEH_MEMORY_STATS MEH_LEAK MEH_CORO_STATS MEH_CORO_TRACE_OUTPUT CXX MEH_LLVM_PREFIX
cd "$root"
shasum -a 256 "$producer" "$base/check.sh" > "$base/$role-inputs.sha256"
for backend in direct llvm; do
 selector=
 [[ $backend != llvm ]] || selector=llvm
 for fixture in string_operator_lifetimes string_operand_lifetimes string_accumulators; do
  prefix=$base/$role-$backend-$fixture
  if ! MEH_BACKEND=$selector gtimeout -k 5 180 "$producer" build "$root/bench/darwin-arm64/$fixture.meh" --stdlib "$root/stdlib" --runtime full --static-runtime --static-stdlib -O balanced --strip=never --force -o "$prefix" > "$prefix.build.log" 2>&1; then cat "$prefix.build.log"; exit 1; fi
  if ! MEH_LEAK=1 gtimeout -k 5 40 "$prefix" > "$prefix.stdout" 2> "$prefix.stderr"; then cat "$prefix.stdout" "$prefix.stderr"; exit 1; fi
  label=${fixture//_/ }
  printf '%s ok\n' "$label" > "$base/$fixture.expected.stdout"
  : > "$base/$fixture.expected.stderr"
  if [[ $fixture != string_operand_lifetimes ]]; then printf '%s stderr ok\n' "$label" > "$base/$fixture.expected.stderr"; fi
  printf 'meh leak report: 0 object(s) never freed (0 bytes total)\n' >> "$base/$fixture.expected.stderr"
  cmp "$base/$fixture.expected.stdout" "$prefix.stdout"
  cmp "$base/$fixture.expected.stderr" "$prefix.stderr"
 done
done
shasum -a 256 -c "$base/$role-inputs.sha256" > "$base/$role-inputs-after"
shasum -a 256 -c "$base/sources.sha256" > "$base/$role-sources-after"
touch "$base/$role-CHECK-DONE"
