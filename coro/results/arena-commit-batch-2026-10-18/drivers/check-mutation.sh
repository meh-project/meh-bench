#!/usr/bin/env bash
set -euo pipefail
out=/tmp/meh-codegen-overhaul/arena-commit-batch
ruby - "$out" <<'RUBY'
p=ARGV.fetch(0)
s=File.read(p+'/unit.meh')
raise 'unexpected fallback guard count' unless s.scan('if fresh == 1 { break }').size==1
File.write(p+'/unit-no-fallback.meh',s.sub('if fresh == 1 { break }','if fresh >= 1 { break }'))
RUBY
MEH_CACHE_DIR="$out/unit-cache" /tmp/meh-codegen-overhaul/coro-loop-cache/root-fixpoint/third build "$out/unit-no-fallback.meh" --stdlib /Users/orb/src/meh/stdlib --runtime full --static-runtime --static-stdlib -Obalanced --force -o "$out/unit-no-fallback" > "$out/unit-no-fallback.build.log" 2>&1
set +e
gtimeout -k 5 60 "$out/unit-no-fallback" > "$out/unit-no-fallback.stdout" 2> "$out/unit-no-fallback.stderr"
status=$?
set -e
[[ $status == 1 ]]
rg -q '^arena mismatch case ' "$out/unit-no-fallback.stdout"
echo 'Fault-injection differential test rejects removal of prefix-progress fallback' > "$out/MUTATION-CHECK"
