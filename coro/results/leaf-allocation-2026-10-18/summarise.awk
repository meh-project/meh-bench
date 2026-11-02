BEGIN {FS=OFS="\t"; print keyNames,"samples","median_ns","p95_ns","median_peak_rss_bytes","maximum_peak_rss_bytes"}
NR==1 {next}
{
 key=$keyFirst
 for(i=keyFirst+1;i<=keyLast;i++) key=key FS $i
 if(!seenKey[key]++) keys[++keyCount]=key
 if(seen[key FS $1]++) {print "duplicate sample" > "/dev/stderr"; bad=1}
 n=++counts[key]
 elapsed[key,n]=$duration
 rss[key,n]=$memory
}
END {
 for(k=1;k<=keyCount;k++) {
  key=keys[k]; n=counts[key]
  if(n!=expected) {print "unexpected count for " key > "/dev/stderr"; bad=1; continue}
  for(i=1;i<=n;i++) {a[i]=elapsed[key,i]; b[i]=rss[key,i]}
  for(i=2;i<=n;i++) {v=a[i];j=i-1;while(j>=1&&a[j]>v){a[j+1]=a[j];j--}a[j+1]=v}
  for(i=2;i<=n;i++) {v=b[i];j=i-1;while(j>=1&&b[j]>v){b[j+1]=b[j];j--}b[j+1]=v}
  mid=int((n+1)/2); median=a[mid]; peak=b[mid]
  if(n%2==0) {median=(a[n/2]+a[n/2+1])/2;peak=(b[n/2]+b[n/2+1])/2}
  p95=int(n*0.95); if(p95<n*0.95) p95++
  print key,n,median,a[p95],peak,b[n]
 }
 if(bad) exit 1
}
