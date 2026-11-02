verbose_direct_programme_tools() {
	awk '
		$1 == "BUILD" && index($2, "/runtime-static/") && $NF == "compiling" {
			if (dependency) bad=1
			dependency=1
		}
		$1 == "BUILD" && index($2, "/runtime-static/") && $NF == "linked" { dependency=0 }
		!dependency {
			n=split($1, part, "/")
			if (part[n] == "llvm-mc") seen=1
			if (part[n] == "opt" || part[n] == "llc") bad=1
		}
		END { exit bad || !seen || dependency }
	' "$1"
}

