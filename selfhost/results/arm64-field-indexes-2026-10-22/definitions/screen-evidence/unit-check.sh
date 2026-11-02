#!/bin/sh
set -eu
root=/Users/orb/src/meh/.bench-work/worktrees/arm64-field-indexes
tmp=/Users/orb/src/meh/.bench-work/evidence/arm64-field-indexes/unit-final
compiler=/Users/orb/src/meh/.bench-work/evidence/arm64-field-indexes/compiler
stdlib=/Users/orb/src/meh/.bench-work/worktrees/arm64-field-indexes/stdlib
timeout=gtimeout
mkdir "$tmp/lookup"
cp "$root/tests/toolchain/fixtures/arm64_class_lookup_unit.meh" "$tmp/lookup/main.meh"
{
	printf '@mod mehc\n@dot strings\n'
	awk '/^fn arm64ClassInfo\(/ { copying=1 } copying { print } copying && /^}/ { exit }' "$root/mehc/arm64_backend.meh"
	for declaration in 'enum TK' 'class SType' 'class FieldInfo'; do
		awk -v start="$declaration" '$0==start { copying=1 } copying { print } copying && /^}/ { exit }' "$root/mehc/compiler/a_types.meh"
	done
	for name in arm64TypeName arm64TypeKey arm64QualifiedNameSuffix arm64DeclaredType; do
		awk -v start="fn $name(" 'index($0,start)==1 { copying=1 } copying { print } copying && /^}/ { exit }' "$root/mehc/arm64_backend.meh"
	done
	sed '/^@mod /d; /^@dot /d' "$root/mehc/arm64_declared_names.meh"
	for name in arm64ClassFieldIndex arm64EnableClassFieldIndexes arm64ClassFieldIndexForState; do
		awk -v start="fn $name(" 'index($0,start)==1 { copying=1 } copying { print } copying && /^}/ { exit }' "$root/mehc/arm64_class_fields.meh"
	done
} > "$tmp/lookup/helper.meh"
for backend in '' llvm; do
	MEH_BACKEND=$backend MEH_CACHE_DIR="$tmp/lookup-cache" "$timeout" -k 5 180 "$compiler" build \
		"$tmp/lookup" --stdlib "$stdlib" --runtime full --static-runtime --static-stdlib \
		-o "$tmp/lookup-unit" --force >"$tmp/lookup.log" 2>&1 || { cat "$tmp/lookup.log" >&2; exit 1; }
	MEH_LEAK=1 "$timeout" -k 5 10 "$tmp/lookup-unit" >"$tmp/lookup.stdout" 2>"$tmp/lookup.stderr"
	printf 'class lookup oracle passed\n' >"$tmp/lookup.expected"
	cmp "$tmp/lookup.expected" "$tmp/lookup.stdout"
	printf 'meh leak report: 0 object(s) never freed (0 bytes total)\n' >"$tmp/lookup.expected"
	cmp "$tmp/lookup.expected" "$tmp/lookup.stderr"
done

