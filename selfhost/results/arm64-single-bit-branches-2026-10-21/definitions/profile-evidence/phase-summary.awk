# Summarise MEH_PHASE records without adding inclusive parent time to children.
# Output paths containing /runtime-static/ are separated from compiler targets.
function phase_kind(path) {
	return index(path, "/runtime-static/") ? "runtime-static" : "target"
}
function phase_value(kind, name) {
	return exclusive[kind SUBSEP name] + 0
}
function phase_inclusive(kind, name) {
	return phase_inclusive_total[kind SUBSEP name] + 0
}
function dependency_prep(kind) {
	return phase_value(kind, "source-load") + phase_value(kind, "build-blocks") + phase_value(kind, "module-hash") + phase_value(kind, "module-decode") + phase_value(kind, "module-tree") + phase_value(kind, "module-load") + phase_value(kind, "resolve")
}
$1 == "MEH_PHASE" && $3 ~ /^[0-9]+ms$/ {
	event_time = $3
	sub(/ms$/, "", event_time)
	event_time += 0
	if (event_seen && event_time < previous_event_time) errors++
	previous_event_time = event_time
	event_seen = 1
}
$1 == "MEH_PHASE" && $2 == "BEGIN" {
	if (NF != 5 || $3 !~ /^[0-9]+ms$/) {
		errors++
		next
	}
	started = $3
	sub(/ms$/, "", started)
	started += 0
	depth++
	phase[depth] = $5
	path[depth] = $4
	kind[depth] = phase_kind($4)
	start[depth] = started
	child_duration[depth] = 0
	kind_key = "span" SUBSEP kind[depth]
	if (!(kind_key in span_seen) || started < span_first[kind_key]) span_first[kind_key] = started
	span_seen[kind_key] = 1
	if (!span_seen["all"] || started < all_first) all_first = started
	span_seen["all"] = 1
	starts++
	next
}
$1 == "MEH_PHASE" && $2 == "END" {
	if (NF != 7 || $3 !~ /^[0-9]+ms$/ || $4 !~ /^[0-9]+ms$/ || ($5 != "ok" && $5 != "error")) {
		errors++
		next
	}
	finished = $3
	sub(/ms$/, "", finished)
	finished += 0
	duration = $4
	sub(/ms$/, "", duration)
	duration += 0
	if (depth == 0 || phase[depth] != $7 || path[depth] != $6 ||
		finished < start[depth] || finished - start[depth] != duration) {
		errors++
		next
	}
	d = depth
	kind_name = kind[d]
	phase_name = phase[d]
	kind_key = "span" SUBSEP kind_name
	if (!(kind_key in span_seen) || finished > span_last[kind_key]) span_last[kind_key] = finished
	if (finished > all_last) all_last = finished
	span_seen[kind_key] = 1
	ends++
	if ($5 == "error") {
		failed++
	} else {
		own_duration = duration - child_duration[d]
		if (own_duration < 0) {
			errors++
		} else {
			phase_inclusive_total[kind_name SUBSEP phase_name] += duration
			exclusive[kind_name SUBSEP phase_name] += own_duration
			exclusive_total += own_duration
		}
	}
	if (d > 1) child_duration[d - 1] += duration
	depth--
	next
}
$1 == "MEH_PHASE" {
	errors++
	next
}
END {
	if (depth != 0 || starts != ends) errors++
	if (errors != 0) {
		printf "phase-summary: invalid trace (starts=%d ends=%d open=%d malformed_or_mismatched=%d)\n", starts, ends, depth, errors > "/dev/stderr"
		exit 2
	}
	if (!span_seen["all"]) {
		print "phase-summary: no phase records" > "/dev/stderr"
		exit 2
	}
	span = all_last - all_first
	unaccounted = span - exclusive_total
	if (format == "numeric") {
		if (failed != 0) {
			printf "phase-summary: numeric output requires a trace with no failed phases (failed=%d)\n", failed > "/dev/stderr"
			exit 2
		}
		# Nanoseconds, one space-separated row for bench/selfhost/run.sh.
		printf "%.0f %.0f %.0f %.0f %.0f %.0f %.0f %.0f %.0f %.0f %.0f %.0f %.0f\n",
			span * 1000000,
			(dependency_prep("target") + dependency_prep("runtime-static") + phase_value("target", "runtime") + phase_value("runtime-static", "runtime")) * 1000000,
			(exclusive["target" SUBSEP "analyse"] + exclusive["runtime-static" SUBSEP "analyse"]) * 1000000,
			phase_value("target", "arm64-reachability") * 1000000,
			phase_value("target", "arm64-validation") * 1000000,
			phase_inclusive("target", "ir") * 1000000,
			phase_inclusive("runtime-static", "ir") * 1000000,
			(phase_value("target", "opt") + phase_value("runtime-static", "opt") + phase_value("target", "partition") + phase_value("runtime-static", "partition")) * 1000000,
			(phase_value("target", "llc") + phase_value("runtime-static", "llc") + phase_value("target", "arm64-functions") + phase_value("target", "arm64-join") + phase_value("target", "arm64-finalise") + phase_value("runtime-static", "arm64-functions") + phase_value("runtime-static", "arm64-join") + phase_value("runtime-static", "arm64-finalise")) * 1000000,
			(phase_value("target", "arm64-assemble") + phase_value("runtime-static", "arm64-assemble")) * 1000000,
			(phase_value("target", "native-sources") + phase_value("target", "arm64-native-sources") + phase_value("runtime-static", "native-sources") + phase_value("runtime-static", "arm64-native-sources")) * 1000000,
			(phase_value("target", "link") + phase_value("target", "arm64-link") + phase_value("runtime-static", "link") + phase_value("runtime-static", "arm64-link")) * 1000000,
			(phase_value("target", "finalise") + phase_value("runtime-static", "finalise")) * 1000000
		exit 0
	}
	if (format != "" && format != "human") {
		printf "phase-summary: unknown format '%s'\n", format > "/dev/stderr"
		exit 2
	}
	printf "phase span: %dms (timestamp extent, not wall-clock build time)\n", span
	printf "successful exclusive phases: %dms; phase-span remainder: %dms (unattributed gaps, failed phases, or overlap)\n", exclusive_total, unaccounted
	printf "paired failed phases: %d (excluded from successful phase totals)\n", failed
	for (i = 1; i <= 2; i++) {
		k = (i == 1 ? "target" : "runtime-static")
		span_key = "span" SUBSEP k
		if (span_seen[span_key]) printf "%s event span: %dms (path-group diagnostic; groups can overlap, not additive)\n", k, span_last[span_key] - span_first[span_key]
		else printf "%s event span: unavailable\n", k
		printf "%s dependency/source prep (exclusive): %dms\n", k, dependency_prep(k)
		printf "%s analysis: inclusive=%dms exclusive=%dms (immediate nested children subtracted)\n", k, phase_inclusive(k, "analyse"), phase_value(k, "analyse")
		printf "%s IR: inclusive=%dms exclusive=%dms\n", k, phase_inclusive(k, "ir"), phase_value(k, "ir")
	}
	printf "target reachability=%dms validation=%dms direct emission=%dms assembler=%dms\n",
		phase_value("target", "arm64-reachability"), phase_value("target", "arm64-validation"),
		phase_value("target", "arm64-functions") + phase_value("target", "arm64-join") + phase_value("target", "arm64-finalise"),
		phase_value("target", "arm64-assemble")
	printf "target LLVM opt/partition=%dms llc=%dms; native sources=%dms link=%dms finalise=%dms\n",
		phase_value("target", "opt") + phase_value("target", "partition"), phase_value("target", "llc"),
		phase_value("target", "native-sources") + phase_value("target", "arm64-native-sources"),
		phase_value("target", "link") + phase_value("target", "arm64-link"), phase_value("target", "finalise")
	printf "runtime-static opt/partition=%dms llc=%dms native sources=%dms link=%dms finalise=%dms\n",
		phase_value("runtime-static", "opt") + phase_value("runtime-static", "partition"), phase_value("runtime-static", "llc"),
		phase_value("runtime-static", "native-sources") + phase_value("runtime-static", "arm64-native-sources"),
		phase_value("runtime-static", "link") + phase_value("runtime-static", "arm64-link"), phase_value("runtime-static", "finalise")
}
