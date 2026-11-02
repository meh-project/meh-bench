#!/usr/bin/env bash
set -euo pipefail
out=/tmp/meh-coro-scalar-inline-20261018
SELFHOST_SCRIPTS_DIR=/Users/orb/src/meh/scripts
. "$SELFHOST_SCRIPTS_DIR/selfhost-lib.sh"
for name in spawnwarm fanout pingpong select numeric_leaf; do
 b=$(selfhost_hash "$out/baseline-bins/$name" "$out")
 c=$(selfhost_hash "$out/candidate-bins/$name" "$out")
 printf '%s %s %s\n' "$name" "$b" "$c"
done
