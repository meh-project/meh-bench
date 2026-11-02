root=File.dirname(__FILE__)
s=File.read("#{root}/codec-c64.c")
s=s.sub('__attribute__((weak)) int64_t dfdeflateMatchLenRaw(', 'static int64_t profileMatchCore(')
s="unknown" if !s.include?('static int64_t profileMatchCore(')
abort 'missing C64 matcher' if s=='unknown'
s += <<'C'
#include <stdio.h>
__attribute__((weak)) uint64_t matchProfileBins[10]={0};
__attribute__((weak)) int64_t dfdeflateMatchLenRaw(uint64_t address,int64_t position,int64_t candidate,int64_t limit)
{
	int64_t result=profileMatchCore(address,position,candidate,limit);
	++matchProfileBins[0]; matchProfileBins[1]+=(uint64_t)result;
	unsigned bin=result<8?2:result<16?3:result<32?4:result<64?5:result<128?6:result<258?7:8;
	++matchProfileBins[bin];
	if (limit<8) ++matchProfileBins[9];
	return result;
}
__attribute__((weak)) void matchProfileReport(void)
{
	fprintf(stderr,"match_profile");
	for (unsigned i=0;i<10;++i) fprintf(stderr," %llu",(unsigned long long)matchProfileBins[i]);
	fprintf(stderr,"\n");
}
C
File.write("#{root}/codec-profile.c",s)
source=File.read('/Users/orb/src/meh/bench/gzip/compare/meh/compress.meh')
source="@impl c matchProfileReport \"#{root}/stdlib/deflate/match_probe.c\"\nextern fn matchProfileReport()\n"+source
source=source.sub('eprintln("bench_peak_rss_bytes {}", os.PeakRSS())', "eprintln(\"bench_peak_rss_bytes {}\", os.PeakRSS())\n\tmatchProfileReport()")
File.write("#{root}/profile.meh",source)
