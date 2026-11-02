#!/usr/bin/env bash
set -euo pipefail
out=${1:?new observer test directory required}
[[ ! -e $out ]]
mkdir "$out"
probe=$(CDPATH= cd -- "$(dirname "$0")" && pwd)
cat > "$out/input" <<'PS'
100 1 10 /tmp/builder
101 100 20 /llvm/opt
102 100 30 /llvm/llc
103 100 40 /llvm/llc
104 101 50 /llvm/clang
200 1 999 /unrelated/llc
PS
awk -v root=100 -v stamp=1792410000000000000 -v raw="$out/subtree" -f "$probe/process-memory.awk" "$out/input" > "$out/actual"
printf '10240\t153600\t20480\t71680\t40960\t2\t51200\t4\n' > "$out/expected"
cmp "$out/expected" "$out/actual"
(( $(wc -l < "$out/subtree") == 5 ))
if awk -F '\t' '$2==200 {found=1} END {exit !found}' "$out/subtree"; then
	printf 'observer included an unrelated process\n' >&2; exit 1
fi
awk -v root=999 -f "$probe/process-memory.awk" "$out/input" > "$out/missing"
printf '0\t0\t0\t0\t0\t0\t0\t0\n' > "$out/zero"
cmp "$out/zero" "$out/missing"
printf 'process subtree and component accounting passed\n'
