#!/usr/bin/env bash
set -euo pipefail
root=/Users/orb/src/meh
base=/tmp/meh-arm64-resume-20261020/bloat-review
work=$base/main-compact-rollback
out=$work/narrow-check
fixture=$base/main-canonical-storage/narrow-object-cost
[[ -f $work/build-DONE && ! -e $out ]] || { printf 'missing fresh rollback compiler or output already exists\n' >&2; exit 1; }
mkdir "$out"
cd "$root"
unset MEH_RUNTIME MEH_RUNTIME_LIB MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_TRACE_PHASES MEH_LEAK MEH_PROFILE_OUTPUT MEH_MEMORY_STATS MEH_CORO_STATS
shasum -a 256 -c "$work/compiler.sha256" > "$out/compiler-before-check"
shasum -a 256 -c "$work/sources.sha256" > "$out/source-before-check"
shasum -a 256 "$0" "$fixture/main.meh" "$fixture/expected.stdout" > "$out/inputs.sha256"
if ! MEH_ARM64_PIPELINE=neon MEH_CACHE_DIR="$out/cache" gtimeout -k 5 180 "$work/mehc" build "$fixture/main.meh" --stdlib "$root/stdlib" --runtime full --static-runtime --static-stdlib -Obalanced --cpu generic --force -o "$out/program" > "$out/build.log" 2>&1; then
 cat "$out/build.log" >&2; exit 1
fi
if ! gtimeout -k 5 60 /usr/bin/time -l -o "$out/programme.resources" "$out/program" > "$out/stdout" 2> "$out/stderr"; then
 cat "$out/stdout" "$out/stderr" >&2; exit 1
fi
cmp "$fixture/expected.stdout" "$out/stdout"
[[ ! -s $out/stderr ]] || { cat "$out/stderr" >&2; exit 1; }
awk '$2=="maximum" && $3=="resident" {rss=$1; count++} END {if(count!=1 || rss<=0)exit 1; printf "%.0f\n",rss}' "$out/programme.resources" > "$out/programme-rss-bytes"
shasum -a 256 -c "$out/inputs.sha256" > "$out/input-after-check"
shasum -a 256 -c "$work/compiler.sha256" > "$out/compiler-after-check"
shasum -a 256 -c "$work/sources.sha256" > "$out/source-after-check"
printf 'Restored compact compiler executes retained-narrow-object checksum and all500000 destructor checks. Programme RSS is one separate observation, not a runtime cohort or heap bytes.\n' > "$out/DONE"
cat "$out/programme-rss-bytes"
