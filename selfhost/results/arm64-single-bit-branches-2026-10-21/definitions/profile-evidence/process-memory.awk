# Input: ps -axo pid=,ppid=,rss=,comm=. Only this job's subtree is retained.
{
	parent[$1] = $2
	rss[$1] = $3 * 1024
	name[$1] = $NF
}
function descend(pid, child, bytes) {
	bytes = rss[pid]
	if (pid != root) {
		children++
		if (name[pid] ~ /(^|\/)opt$/) opt += rss[pid]
		else if (name[pid] ~ /(^|\/)llc$/) {
			workers++
			llc += rss[pid]
			if (rss[pid] > maxWorker) maxWorker = rss[pid]
		} else other += rss[pid]
	}
	if (raw != "") printf "%s\t%s\t%s\t%.0f\t%s\n", stamp,pid,parent[pid],rss[pid],name[pid] >> raw
	for (child in parent) if (parent[child] == pid) bytes += descend(child)
	return bytes
}
END {
	total = 0
	if (root in rss) total = descend(root)
	printf "%.0f\t%.0f\t%.0f\t%.0f\t%.0f\t%d\t%.0f\t%d\n",rss[root]+0,total,opt+0,llc+0,maxWorker+0,workers+0,other+0,children+0
}
