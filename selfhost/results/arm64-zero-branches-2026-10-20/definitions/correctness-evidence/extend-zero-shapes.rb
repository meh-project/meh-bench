file = '/tmp/meh-arm64-zero-branches-20261020/bench/darwin-arm64/runner/checks/08_numeric_codegen.sh'
source = File.read(file)
anchor = 'for name in defaultZero localInit localReassign branchAssign branchDeclarationFallback capacity compoundCachedRHS nestedCompoundTarget callFallback narrowFallback loopFallback; do'
raise 'slice anchor differs' unless source.scan(anchor).size == 1
source.sub!(anchor, anchor.sub('; do', ' zeroWidths zeroEffectBranches zeroExpression zeroFloatFallback zeroNonzeroFallback; do'))
anchor = "\tprintf 'scalar local cache check: assigned locals use remaining registers; compound targets and excess locals stay stack-backed\\n'\n"
raise 'result anchor differs' unless source.scan(anchor).size == 1
checks = <<~'SH'
	for spec in branchAssign:cbnz nestedCompoundTarget:cbz zeroWidths:cbz zeroWidths:cbnz zeroEffectBranches:cbz zeroEffectBranches:cbnz zeroExpression:cbnz; do
		name="${spec%%:*}"; reg="${spec#*:}"
		grep -Eq "[[:space:]]$reg[[:space:]]+x[0-9]+," "$TMP/local-scalar-local-cache-$name.disassembly" || {
			printf 'error: zero comparison in %s did not select %s\n' "$name" "$reg" >&2; return 1;
		}
	done
	for name in zeroFloatFallback zeroNonzeroFallback; do
		if grep -Eq '[[:space:]]cbn?z[[:space:]]' "$TMP/local-scalar-local-cache-$name.disassembly"; then
			printf 'error: %s incorrectly selected an integer zero branch\n' "$name" >&2; return 1;
		fi
	done
SH
checks = checks.lines.map { |line| "\t" + line }.join
source.sub!(anchor, checks + anchor.sub('compound targets and excess locals stay stack-backed', 'compound targets and excess locals stay stack-backed; integer zero branches retain truth tables'))
File.write(file, source)
