#!/usr/bin/env bash
set -euo pipefail
work=/tmp/meh-codegen-overhaul/coro-loop-cache
out="$work/numeric-routing-diagnostic"
[[ -s $work/registered-rebaseline/timing/DONE && -s $work/lock-diagnostics-current/DONE ]]
mkdir "$out/builds" "$out/builders" "$out/observations"
cp "$work/root-fixpoint/third" "$out/builders/current"
shasum -a 256 "$out/builders/current" > "$out/builder.sha256"
shasum -a 256 -c "$out/sources.sha256" > "$out/source-validation-before"
unset MEH_RUNTIME MEH_RUNTIME_LIB MEH_BACKEND_OBJECT_ONLY MEH_TRACE_PHASES
unset MEH_CORO_STATS MEH_CORO_TIMING_RATE MEH_PROFILE_OUTPUT MEH_CORO_TRACE_OUTPUT MEH_MEMORY_STATS
unset MEH_ARENA MEH_ARENA_SIZE MEH_CORO_SECRECY MEH_STACK_SIZE MEH_STACK_LIMIT
export MEH_ARM64_PIPELINE=neon MEH_CACHE_DIR="$out/cache"
timeout_bin=$(command -v gtimeout || command -v timeout)
for variant in native llvm; do
 backend=
 if [[ $variant == llvm ]]; then backend=llvm; fi
 binary="$out/builds/$variant"
 if ! MEH_BACKEND=$backend "$timeout_bin" -k 5 240 "$out/builders/current" build "$out/routing.meh" --stdlib "$out/stdlib" \
  --runtime full --static-runtime --static-stdlib -Obalanced --force -o "$binary" > "$out/$variant.build.log" 2>&1; then cat "$out/$variant.build.log" >&2; exit 1; fi
 for warm in 0 1; do
  for share in 1024 2; do
   for take in 256 1; do
    prefix="$out/observations/smoke-$variant-$warm-$share-$take"
    if ! MEHPROCS=4 BENCH_COUNT=1000 BENCH_FAMILY=1 BENCH_WARM_POOL=$warm MEH_DIAGNOSTIC_SHARE_THRESHOLD=$share MEH_DIAGNOSTIC_TAKE_BATCH=$take MEH_LEAK=1 \
     "$timeout_bin" -k 5 30 "$binary" > "$prefix.stdout" 2> "$prefix.stderr"; then cat "$prefix.stdout" "$prefix.stderr" >&2; exit 1; fi
    printf 'meh leak report: 0 object(s) never freed (0 bytes total)\n' > "$out/expected-leaks"
    cmp "$out/expected-leaks" "$prefix.stderr"
    ruby "$out/parse-output.rb" "$prefix.stdout" 1 1000 4 "$warm" "$share" "$take" > "$prefix.parsed"
   done
  done
 done
 echo "$variant routing smoke checks pass"
done
shasum -a 256 "$out/builds/"* > "$out/programs.sha256"
unset MEH_LEAK
printf 'sample\tfamily\tworkers\twarm\tshare_threshold\ttake_batch\tvariant\telapsed_ns\tpeak_rss_bytes\tworkers_observed\tmaximum_inflight_kernels\tevents\n' > "$out/samples.tsv"
modes=('0 1024 256' '0 1024 1' '0 2 256' '0 2 1' '1 1024 256' '1 1024 1' '1 2 256' '1 2 1')
for sample in 1 2 3; do
 for family in 0 1; do
  for workers in 1 2 4 10; do
   for ((offset=0;offset<8;offset++)); do
    read -r warm share take <<< "${modes[$(((sample-1+offset)%8))]}"
    order=(native llvm)
    if ((sample%2==0)); then order=(llvm native); fi
    for variant in "${order[@]}"; do
     prefix="$out/observations/$sample-$family-$workers-$warm-$share-$take-$variant"
     if ! MEHPROCS=$workers BENCH_COUNT=16000000 BENCH_FAMILY=$family BENCH_WARM_POOL=$warm MEH_DIAGNOSTIC_SHARE_THRESHOLD=$share MEH_DIAGNOSTIC_TAKE_BATCH=$take \
      "$timeout_bin" -k 5 30 "$out/builds/$variant" > "$prefix.stdout" 2> "$prefix.stderr"; then cat "$prefix.stdout" "$prefix.stderr" >&2; exit 1; fi
     [[ ! -s $prefix.stderr ]]
     parsed=$(ruby "$out/parse-output.rb" "$prefix.stdout" "$family" 16000000 "$workers" "$warm" "$share" "$take")
     printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$sample" "$family" "$workers" "$warm" "$share" "$take" "$variant" "$parsed" >> "$out/samples.tsv"
    done
   done
  done
 done
 echo "routing diagnostic round $sample complete"
done
shasum -a 256 -c "$out/programs.sha256" > "$out/program-validation"
shasum -a 256 -c "$out/builder.sha256" > "$out/builder-validation"
shasum -a 256 -c "$out/sources.sha256" > "$out/source-validation-after"
echo complete > "$out/DONE"
