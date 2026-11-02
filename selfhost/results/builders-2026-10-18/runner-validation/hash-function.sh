runtime_hashes() {
	local prefix="$1"
	# Archive member names include temporary build timestamps. Compare every
	# member's complete object bytes in order; retain the original names too.
	(cd "$out/cache"; rg --files runtime-static -g '*.a' | LC_ALL=C sort |
		while IFS= read -r file; do
			local index=0 member digest
			"$ar_tool" t "$file" >"$prefix.runtime-members"
			while IFS= read -r member; do
				# Apple's ar lists its archive index; LLVM's ar omits it.
				case "$member" in __.SYMDEF|__.SYMDEF\ SORTED|/|//|/SYM64/) continue ;; esac
				index=$((index + 1))
				digest=$("$ar_tool" p "$file" "$member" | shasum -a 256)
				printf '%s\t%d\t%s\n' "$file" "$index" "${digest%% *}"
			done <"$prefix.runtime-members"
			[ "$index" -gt 0 ]
		done)
}
