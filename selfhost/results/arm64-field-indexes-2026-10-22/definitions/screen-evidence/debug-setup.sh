#!/bin/sh
set -eu
root=/Users/orb/src/meh/.bench-work/worktrees/arm64-field-indexes
tmp=/Users/orb/src/meh/.bench-work/evidence/arm64-field-indexes/debug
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
