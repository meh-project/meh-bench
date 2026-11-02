#!/usr/bin/env bash
set -euo pipefail
root=/Users/orb/src/meh
tree=/tmp/meh-arm64-single-bit-branches-20261021
base=/tmp/meh-arm64-resume-20261020/bloat-review/single-bit-branches
out=$base/focused-v2
compiler=$base/selfhost/stages/third
wrapper=/tmp/meh-arm64-resume-20261019/arm64-addsub-immediates/broad-validation/controls/compiler.sh
[[ -f $base/CONFIRMED && -f $base/width-language/DONE && ! -e $out ]] || exit 1
mkdir "$out"
cd "$tree"
ulimit -c 0
unset MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_RUNTIME MEH_RUNTIME_LIB MEH_TRACE_PHASES MEH_MEMORY_STATS MEH_LEAK MEH_PROFILE_OUTPUT MEH_CORO_STATS
cp "$base/selfhost/compiler-inputs.sha256" "$out/compiler-inputs.sha256"
shasum -a 256 -c "$out/compiler-inputs.sha256" > "$out/core-before-check"
shasum -a 256 -c "$base/selfhost/stages.sha256" > "$out/stages-before-check"
shasum -a 256 "$compiler" > "$out/compiler.sha256"
shasum -a 256 "$0" "$wrapper" > "$out/drivers.sha256"
snapshot() {
 rg --files mehc stdlib scripts bench/darwin-arm64 tests -g '*.meh' -g '*.c' -g '*.h' -g '*.s' -g '*.ll' -g '*.sh' -g '*.pl' | LC_ALL=C sort | while IFS= read -r file; do shasum -a 256 "$file"; done
}
snapshot > "$out/current-inputs-before.sha256"
# Preserve the old broad run's manifest. Replace only the two changed test
# hashes in a NEW expected manifest, then compare the complete file inventory.
ruby - "$base/wider/inventory-after.sha256" "$out/current-inputs-before.sha256" "$out/expected-inputs.sha256" "$out/changed-test-inputs.tsv" <<'RUBY'
def read_manifest(path)
 out={}
 File.foreach(path) do |line|
  hash,name=line.chomp.split('  ',2)
  raise 'invalid or repeated manifest row' unless hash && hash.match(/\A[0-9a-f]{64}\z/) && name && !out.key?(name)
  out[name]=hash
 end
 out
end
old=read_manifest(ARGV.fetch(0));current=read_manifest(ARGV.fetch(1))
allowed=%w[bench/darwin-arm64/local_scalar_local_cache.meh bench/darwin-arm64/runner/checks/08_numeric_codegen.sh]
raise 'source file inventory changed' unless old.keys.sort==current.keys.sort
changed=old.keys.select{|n|old[n]!=current[n]}.sort
raise "unexpected changed inputs: #{changed.inspect}" unless changed==allowed.sort
File.write(ARGV.fetch(3),"file\toriginal_sha256\tcurrent_sha256\n"+allowed.map{|n|[n,old[n],current[n]].join("\t")+"\n"}.join)
allowed.each{|n|old[n]=current[n]}
File.write(ARGV.fetch(2),old.sort.map{|n,h|"#{h}  #{n}\n"}.join)
RUBY
cmp "$out/expected-inputs.sha256" "$out/current-inputs-before.sha256"
(cd "$tree"; rg --files stdlib -g '*.meh' -g '*.c' -g '*.h' -g '*.s' -g '*.ll' | LC_ALL=C sort | while IFS= read -r file; do shasum -a 256 "$file"; done) > "$out/candidate-stdlib.sha256"
(cd "$root"; rg --files stdlib -g '*.meh' -g '*.c' -g '*.h' -g '*.s' -g '*.ll' | LC_ALL=C sort | while IFS= read -r file; do shasum -a 256 "$file"; done) > "$out/root-stdlib.sha256"
cmp "$out/candidate-stdlib.sha256" "$out/root-stdlib.sha256"
cp "$base/wider/revision" "$out/original-broad-revision"
git merge-base --is-ancestor "$(cat "$out/original-broad-revision")" HEAD
git rev-parse HEAD > "$out/revision"
git status --short > "$out/status-before"
git diff --binary > "$out/source-before.patch"
bash -n "$tree/bench/darwin-arm64/runner/checks/08_numeric_codegen.sh"
if ! MEH_VALIDATION_COMPILER="$compiler" MEHC="$wrapper" bash "$tree/bench/darwin-arm64/run.sh" check_scalar_local_cache > "$out/check.log" 2>&1; then
 tail -n 80 "$out/check.log" >&2
 exit 1
fi
snapshot > "$out/current-inputs-after.sha256"
cmp "$out/expected-inputs.sha256" "$out/current-inputs-after.sha256"
shasum -a 256 -c "$out/compiler.sha256" > "$out/compiler-after-check"
shasum -a 256 -c "$base/selfhost/stages.sha256" > "$out/stages-after-check"
shasum -a 256 -c "$out/drivers.sha256" > "$out/driver-after-check"
git status --short > "$out/status-after"
git diff --binary > "$out/source-after.patch"
cmp "$out/status-before" "$out/status-after"
cmp "$out/source-before.patch" "$out/source-after.patch"
[[ $(git rev-parse HEAD) == "$(cat "$out/revision")" ]]
printf 'Both backend semantics and scoped object checks pass for nominal-width-exceeding masks, widening before AND and narrowing after AND. Existing scalar family remains three compiler calls; no new test entrypoint or fixture. Compiled core and third-generation producer unchanged, only two explicit test input hashes differ from the preserved broad inventory; all current full inventory/compiler/tool/revision/status guards pass. No performance or promotion claim.\n' > "$out/DONE"
cat "$out/check.log"
