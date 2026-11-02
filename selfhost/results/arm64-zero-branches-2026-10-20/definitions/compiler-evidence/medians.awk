BEGIN {
	FS = "\t"
	numeric = "^[0-9]+([.][0-9]+)?$"
	integer = "^[0-9]+$"
	if (backends == "") backends = "llvm darwin-arm64"
	backend_count = split(backends, backend_names, " ")
	for (b = 1; b <= backend_count; b++) allowed_backend[backend_names[b]] = 1
	if (fixtures == "") fixtures = "hot_loop float_math string_scan interface_dispatch"
	fixture_count = split(fixtures, fixture_names, " ")
	for (f = 1; f <= fixture_count; f++) allowed_fixture[fixture_names[f]] = 1
}
NR == 1 {
	if ($0 != "fixture\tbackend\tsample\tbatch_count\tstatus\twall_s_per_run\tuser_s_per_run\tsystem_s_per_run\tmaxrss_bytes") {
		print "unexpected timing TSV header" > "/dev/stderr"; failed = 1
	}
	next
}
{
	if (NF != 9 || !allowed_fixture[$1] ||
		!allowed_backend[$2] || $3 !~ integer || $4 !~ integer || $4 != batches || $5 != 0 ||
		$6 !~ numeric || $7 !~ numeric || $8 !~ numeric || $9 !~ integer) {
		printf "invalid timing row %d\n", NR > "/dev/stderr"; failed = 1; next
	}
	if ($3 < 1 || $3 > samples) {
		printf "sample out of range at row %d\n", NR > "/dev/stderr"; failed = 1; next
	}
	key = $1 SUBSEP $2
	pair = key SUBSEP $3
	if (seen[pair]++) {
		printf "duplicate sample for %s/%s at row %d\n", $1, $2, NR > "/dev/stderr"; failed = 1; next
	}
	count[key]++
	for (m = 1; m <= 4; m++) value[key SUBSEP m SUBSEP count[key]] = $(m + 5)
}
END {
	for (f = 1; f <= fixture_count; f++) {
		name = fixture_names[f]
		for (b = 1; b <= backend_count; b++) {
			kind = backend_names[b]
			key = name SUBSEP kind
			if (count[key] != samples) {
				printf "%s/%s has %d samples, expected %d\n", name, kind, count[key] + 0, samples > "/dev/stderr"
				failed = 1; continue
			}
			for (s = 1; s <= samples; s++) {
				pair = key SUBSEP s
				if (!seen[pair]) { printf "missing %s/%s sample %d\n", name, kind, s > "/dev/stderr"; failed = 1 }
			}
			for (m = 1; m <= 4; m++) {
				for (i = 1; i <= samples; i++) sorted[i] = value[key SUBSEP m SUBSEP i] + 0
				for (i = 2; i <= samples; i++) {
					v = sorted[i]; j = i - 1
					while (j >= 1 && sorted[j] > v) { sorted[j + 1] = sorted[j]; j-- }
					sorted[j + 1] = v
				}
				if (samples % 2) median = sorted[(samples + 1) / 2]
				else median = (sorted[samples / 2] + sorted[samples / 2 + 1]) / 2
				med[key SUBSEP m] = median
			}
			printf "%s\t%s\t%d\t%d\t%.6f\t%.6f\t%.6f\t%.0f\n", name, kind, samples, batches,
				med[key SUBSEP 1], med[key SUBSEP 2], med[key SUBSEP 3], med[key SUBSEP 4]
		}
	}
	if (failed) exit 1
}
