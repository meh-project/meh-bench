#!/bin/bash
set -euo pipefail
out=/tmp/meh-gzip-insert-range-20261018
SELFHOST_SCRIPTS_DIR=/Users/orb/src/meh/scripts
. "$SELFHOST_SCRIPTS_DIR/selfhost-lib.sh"
printf 'programme\tsha256\tnormalised_sha256\n'
for programme in baseline candidate profile profile-symbols; do
 raw=$(shasum -a 256 "$out/$programme"); raw=${raw%% *}
 normalized=$(selfhost_hash "$out/$programme" "$out")
 printf '%s\t%s\t%s\n' "$programme" "$raw" "$normalized"
done
