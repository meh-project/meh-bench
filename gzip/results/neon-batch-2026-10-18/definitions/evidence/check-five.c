#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
int64_t match64(uint64_t, int64_t, int64_t, int64_t);
int64_t match64batch(uint64_t,int64_t,int64_t,int64_t);
int64_t match128batch(uint64_t,int64_t,int64_t,int64_t);
int64_t match128prefix(uint64_t,int64_t,int64_t,int64_t);
uint64_t gzipGuardAlloc(uint64_t);
void gzipGuardFree(uint64_t);
int64_t match128prefix16(uint64_t,int64_t,int64_t,int64_t);
static unsigned long cases;
static void check(uint8_t *data, int64_t position, int64_t candidate, int64_t limit)
{
	int64_t expected = 0;
	while (expected < limit && data[position + expected] == data[candidate + expected]) ++expected;
	int64_t (*functions[])(uint64_t,int64_t,int64_t,int64_t)={match64,match64batch,match128batch,match128prefix,match128prefix16};
	for (unsigned i=0;i<5;++i) {
		int64_t result=functions[i]((uint64_t)(uintptr_t)data,position,candidate,limit);
		if (result!=expected) {
			fprintf(stderr,"matcher %u distance %lld limit %lld expected %lld got %lld\n",i,(long long)(position-candidate),(long long)limit,(long long)expected,(long long)result);
			exit(1);
		}
	}
	++cases;
}
int main(void)
{
	const int64_t distances[] = {1,2,3,4,7,8,9,15,16,17,31,32,63,64,127,128,255,256,257};
	for (unsigned d = 0; d < sizeof(distances)/sizeof(distances[0]); ++d) {
		int64_t distance = distances[d], offset = distance%7;
		for (int64_t limit = 0; limit <= 258; ++limit) {
			uint8_t *data = (uint8_t *)(uintptr_t)gzipGuardAlloc(offset + distance + limit);
			if (!data) return 2;
			for (int64_t i = 0; i < offset + distance + limit; ++i) data[i] = i%distance;
			check(data,offset+distance,offset,limit);
			if (limit == 258) {
				for (int64_t mismatch = 0; mismatch < limit; ++mismatch) {
					data[offset+distance+mismatch] ^= 255;
					check(data,offset+distance,offset,limit);
					data[offset+distance+mismatch] ^= 255;
				}
			}
			gzipGuardFree((uint64_t)(uintptr_t)data);
		}
	}
	uint8_t *data = malloc(33040);
	if (!data) return 2;
	for (int64_t distance = 32767; distance <= 32768; ++distance) {
		for (int64_t i=0;i<distance+258;++i) data[i]=i%distance;
		check(data,distance,0,258);
		for (int64_t mismatch=0;mismatch<258;++mismatch) {
			data[distance+mismatch] ^= 255;
			check(data,distance,0,258);
			data[distance+mismatch] ^= 255;
		}
	}
	free(data);
	printf("batched matcher: %lu guarded/mismatch cases passed\n",cases);
}
