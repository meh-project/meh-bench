#!/usr/bin/env bash
set -euo pipefail
out=/tmp/meh-clz-code-index-20261018
SELFHOST_SCRIPTS_DIR=/Users/orb/src/meh/scripts
. "$SELFHOST_SCRIPTS_DIR/selfhost-lib.sh"
for variant in baseline distance both; do
 a=$(selfhost_hash "$out/uncached/$variant/compress" "$out")
 b=$(selfhost_hash "$out/$variant/compress" "$out")
 printf '%s %s %s\n' "$variant" "$a" "$b"
done
