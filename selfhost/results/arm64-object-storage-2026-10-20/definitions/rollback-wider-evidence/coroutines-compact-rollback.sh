#!/usr/bin/env bash
set -euo pipefail
compiler=${1:?compiler required}
root=/Users/orb/src/meh
out=${2:?output required}
mkdir -p "$out"
for backend in darwin-arm64 llvm; do
 export MEH_BACKEND=${backend#darwin-arm64}
 MEH_VALIDATION_COMPILER=$compiler bash "$root/tests/concurrency/stack_migration_test.sh" /tmp/meh-arm64-resume-20261019/llvm-ir-fragments/validation/controls/gzip-compiler.sh
 MEH_CACHE_DIR="$out/cache-$backend" "$compiler" build "$root/tests/concurrency/scoped_owner_cancel.meh" --stdlib "$root/stdlib" --runtime full --static-runtime --static-stdlib --force -o "$out/cancel-$backend"
 for workers in 1 4; do
  MEHPROCS=$workers gtimeout -k 5 20 "$out/cancel-$backend" > "$out/cancel-$backend-$workers.stdout" 2> "$out/cancel-$backend-$workers.stderr"
  [[ ! -s $out/cancel-$backend-$workers.stdout && ! -s $out/cancel-$backend-$workers.stderr ]] || { cat "$out/cancel-$backend-$workers.stdout" "$out/cancel-$backend-$workers.stderr" >&2; exit 1; }
 done
done
printf 'stack migration and scoped owner cancellation passed on direct and LLVM backends\n'
