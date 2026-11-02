#!/usr/bin/env bash
set -euo pipefail
main=/Users/orb/src/meh
root=$main/.bench-work/worktrees/arm64-string-result-accumulators
base=$main/.bench-work/evidence/arm64-string-result-accumulators
producer=$base/mehc-optimised
(( $(du -sk "$main/.bench-work" | awk '{print $1}') * 1024 + 125000000 < 3000000000 )) || exit 1
export TMPDIR=$base/tmp MEHPROCS=1 MEH_LLVM_SHARDS=1 MEH_ARM64_PIPELINE=neon MEH_CACHE_DIR=$base/test-cache
unset MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_RUNTIME MEH_RUNTIME_LIB MEH_PROFILE MEH_LEAK MEH_TRACE_PHASES MEH_LLVM_PREFIX
cd "$root"
git diff --binary > "$base/source.patch"
git rev-parse HEAD > "$base/revision"
git ls-files -z mehc stdlib scripts tests/toolchain/iopkg.meh bench/darwin-arm64/string_accumulators.meh | xargs -0 shasum -a 256 > "$base/sources.sha256"
shasum -a 256 "$producer" "$base/check-optimised.sh" > "$base/optimised-inputs.sha256"
for backend in direct llvm; do
 selector=$backend; [[ $backend != direct ]] || selector=
 for label in strings io; do
  fixture=$root/bench/darwin-arm64/string_accumulators.meh
  [[ $label != io ]] || fixture=$root/tests/toolchain/iopkg.meh
  prefix=$base/optimised-$backend-$label
  if ! MEH_BACKEND=$selector gtimeout -k 5 180 "$producer" build "$fixture" --stdlib "$root/stdlib" --runtime full --static-runtime --static-stdlib -O balanced --strip=never --force -o "$prefix" > "$prefix.build.log" 2>&1; then cat "$prefix.build.log"; exit 1; fi
  if ! MEH_LEAK=1 gtimeout -k 5 30 "$prefix" > "$prefix.stdout" 2> "$prefix.stderr"; then cat "$prefix.stdout" "$prefix.stderr"; exit 1; fi
  if [[ $label == strings ]]; then
   printf 'string accumulators ok\n' > "$base/strings.expected.stdout"
   printf 'string accumulators stderr ok\nmeh leak report: 0 object(s) never freed (0 bytes total)\n' > "$base/strings.expected.stderr"
  else
   printf 'io ok\n' > "$base/io.expected.stdout"
   printf 'meh leak report: 0 object(s) never freed (0 bytes total)\n' > "$base/io.expected.stderr"
  fi
  cmp "$base/$label.expected.stdout" "$prefix.stdout"
  cmp "$base/$label.expected.stderr" "$prefix.stderr"
 done
done
shasum -a 256 -c "$base/optimised-inputs.sha256" > "$base/optimised-inputs-after"
shasum -a 256 -c "$base/sources.sha256" > "$base/optimised-sources-after"
touch "$base/OPTIMISED-CHECK-DONE"
