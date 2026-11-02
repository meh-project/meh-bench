#include <stdint.h>
#include <inttypes.h>
#include <stdio.h>
#include <stdlib.h>
#include <time.h>
int64_t match64(uint64_t,int64_t,int64_t,int64_t);
int64_t match64batch(uint64_t,int64_t,int64_t,int64_t);
int64_t match128batch(uint64_t,int64_t,int64_t,int64_t);
int64_t match128prefix(uint64_t,int64_t,int64_t,int64_t);
static uint64_t now(void)
{
	struct timespec time;
	if (clock_gettime(CLOCK_MONOTONIC_RAW,&time)) exit(2);
	return (uint64_t)time.tv_sec*1000000000 + time.tv_nsec;
}
int main(int argc,char **argv)
{
	if (argc != 5) return 2;
	int mode=atoi(argv[1]), limit=atoi(argv[2]), mismatch=atoi(argv[3]), distance=atoi(argv[4]);
	if (mode<0 || mode>3 || limit<1 || limit>258 || distance<1 || distance>32768 || mismatch>=limit) return 2;
	uint8_t data[33040];
	for (int i=0;i<distance+limit;++i) data[i]=i%distance;
	if (mismatch>=0) data[distance+mismatch]^=255;
	int64_t expected=0;
	while (expected<limit && data[distance+expected]==data[expected]) ++expected;
	int64_t sum=0;
	const int iterations=3000000;
	uint64_t started=now();
#define LOOP(fn) for(int i=0;i<iterations;++i) sum+=fn((uint64_t)(uintptr_t)data,distance,0,limit)
	if (mode==0) { LOOP(match64); }
	else if (mode==1) { LOOP(match64batch); }
	else if (mode==2) { LOOP(match128batch); }
	else { LOOP(match128prefix); }
#undef LOOP
	uint64_t elapsed=now()-started;
	if (sum!=expected*iterations) return 1;
	printf("kernel_time_ns %" PRIu64 "\nkernel_checksum %" PRId64 "\n",elapsed,sum);
}
