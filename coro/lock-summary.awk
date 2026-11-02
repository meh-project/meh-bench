# Validate one complete native lock report and aggregate physical locks by kind.
function reject(message) {
	printf "lock summary: line %d: %s\n", NR, message > "/dev/stderr"
	bad = 1
}
BEGIN {
	nkeys = split("kind acquisitions failures polls wait_samples wait_ns wait_max_ns hold_samples hold_ns hold_max_ns", keys, " ")
	for (i=1; i<=nkeys; i++) allowed[keys[i]]=1
	nkinds = split("state wake arena slab pool stats other", kinds, " ")
	for (i=1; i<=nkinds; i++) known[kinds[i]]=1
}
$1 == "MEHLOCKPROFILE" { if (NF!=2 || $2 !~ /^[12]$/ || header++) reject("invalid or duplicate header"); version=$2; next }
$1 == "clock_source" {
	if (version!=2 || NF!=2 || ($2!="CLOCK_MONOTONIC_RAW" && $2!="CLOCK_MONOTONIC") || sources++) reject("invalid or duplicate clock source")
	next
}
$1 == "clock_resolution_ns" {
	if (version!=2 || NF!=2 || $2 !~ /^[1-9][0-9]*$/ || resolutions++) reject("invalid or duplicate clock resolution")
	next
}
$1 == "rate" { if (NF!=2 || $2 !~ /^[1-9][0-9]*$/ || $2!=rate || rates++) reject("invalid sample rate"); next }
$1 == "untracked_hook_calls" { if (NF!=2 || $2!="0" || untracked++) reject("untracked hooks or duplicate counter"); next }
$1 == "clock_errors" { if (NF!=2 || $2!="0" || clocks++) reject("clock errors or duplicate counter"); next }
$1 == "end" { if (NF!=2 || $2 !~ /^[1-9][0-9]*$/ || ends++) reject("invalid or duplicate end marker"); expected_rows=$2+0; next }
$1 == "lock" {
	if (ends) { reject("record after end marker"); next }
	if (NF!=nkeys+2 || $2 !~ /^[0-9a-f]+$/ || addresses[$2]++) { reject("invalid or duplicate lock record"); next }
	delete value
	for (i=3; i<=NF; i++) {
		if (split($i, pair, "=")!=2 || !allowed[pair[1]] || pair[1] in value) { reject("invalid field"); continue }
		value[pair[1]]=pair[2]
	}
	for (i=1; i<=nkeys; i++) {
		key=keys[i]
		if (!(key in value) || (key!="kind" && value[key] !~ /^[0-9]+$/)) reject("missing or nonnumeric field")
	}
	kind=value["kind"]
	if (!known[kind]) reject("unknown lock kind")
	if (value["acquisitions"]+0 < value["wait_samples"]+0 || value["wait_samples"]+0 != value["hold_samples"]+0) reject("unpaired acquisitions and releases")
	for (j=1; j<=2; j++) {
		prefix=(j==1 ? "wait" : "hold")
		count=value[prefix "_samples"]+0; total=value[prefix "_ns"]+0; maximum=value[prefix "_max_ns"]+0
		if ((!count && (total || maximum)) || (count && (maximum>total || maximum*count<total))) reject("inconsistent latency totals")
	}
	if (bad) next
	records[kind]++
	for (i=2; i<=nkeys; i++) {
		key=keys[i]
		if (key ~ /_max_ns$/) { if (value[key]+0>sum[kind,key]) sum[kind,key]=value[key]+0 }
		else sum[kind,key]+=value[key]
	}
	nrows++
	nacquisitions+=value["acquisitions"]
	next
}
{ reject("unexpected report text") }
END {
	if (header!=1 || rates!=1 || untracked!=1 || clocks!=1 || ends!=1 || nrows!=expected_rows || !nrows || !nacquisitions) {
		print "lock summary: incomplete report" > "/dev/stderr"; bad=1
	}
	if (version==2 && (sources!=1 || resolutions!=1)) reject("missing clock metadata")
	if (bad) exit 1
	for (i=1; i<=nkinds; i++) {
		kind=kinds[i]
		if (!records[kind]) continue
		count=sum[kind,"wait_samples"]
		wait_mean=(count ? sprintf("%.2f",sum[kind,"wait_ns"]/count) : "NA")
		hold_mean=(count ? sprintf("%.2f",sum[kind,"hold_ns"]/count) : "NA")
		wait_max=(count ? sprintf("%.0f",sum[kind,"wait_max_ns"]) : "NA")
		hold_max=(count ? sprintf("%.0f",sum[kind,"hold_max_ns"]) : "NA")
		printf "%s\t%d\t%d\t%s\t%d\t%.0f\t%.0f\t%.0f\t%.0f\t%s\t%s\t%s\t%s\n", workload,workers,rate,kind,records[kind],
			sum[kind,"acquisitions"],sum[kind,"failures"],sum[kind,"polls"],count,wait_mean,wait_max,hold_mean,hold_max
	}
}
