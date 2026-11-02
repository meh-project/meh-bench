#define MATCH_NAME dfdeflateMatchLenRaw
#define USE_NEON 1
#define PREFIX_GATE 2
#include <stdint.h>
#include <string.h>
#include <arm_neon.h>
#ifndef MATCH_NAME
#define MATCH_NAME matchBatch
#endif
#ifndef USE_NEON
#define USE_NEON 1
#endif
#ifndef PREFIX_GATE
#define PREFIX_GATE 0
#endif
static inline uint64_t word(const uint8_t *p)
{
	uint64_t value;
	memcpy(&value,p,sizeof(value));
	return value;
}
static inline int64_t first_difference(const uint8_t *a,const uint8_t *b)
{
	for (int64_t i=0;i<64;i+=8) {
		uint64_t difference=word(a+i)^word(b+i);
		if (difference) return i+(__builtin_ctzll(difference)>>3);
	}
	return 64;
}
__attribute__((weak)) int64_t MATCH_NAME(uint64_t address,int64_t position,int64_t candidate,int64_t limit)
{
	const uint8_t *a=(const uint8_t *)(uintptr_t)address+position;
	const uint8_t *b=(const uint8_t *)(uintptr_t)address+candidate;
	int64_t length=0;
#if PREFIX_GATE
	if (limit>=8) {
		uint64_t difference=word(a)^word(b);
		if (difference) return __builtin_ctzll(difference)>>3;
		if (limit<64) length=8;
#if PREFIX_GATE == 2
		if (limit>=16) {
			uint64_t second=word(a+8)^word(b+8);
			if (second) return 8+(__builtin_ctzll(second)>>3);
			if (limit<64) length=16;
		}
#endif

	}
#endif
	while (length+64<=limit) {
#if USE_NEON
		uint8x16_t d0=veorq_u8(vld1q_u8(a+length),vld1q_u8(b+length));
		uint8x16_t d1=veorq_u8(vld1q_u8(a+length+16),vld1q_u8(b+length+16));
		uint8x16_t d2=veorq_u8(vld1q_u8(a+length+32),vld1q_u8(b+length+32));
		uint8x16_t d3=veorq_u8(vld1q_u8(a+length+48),vld1q_u8(b+length+48));
		uint8x16_t different=vorrq_u8(vorrq_u8(d0,d1),vorrq_u8(d2,d3));
		uint8x16_t equal=vceqq_u8(different,vdupq_n_u8(0));
		uint8x8_t packed=vshrn_n_u16(vreinterpretq_u16_u8(equal),4);
		uint64_t mask=vget_lane_u64(vreinterpret_u64_u8(packed),0);
		if (mask!=UINT64_MAX) return length+first_difference(a+length,b+length);
#else
		uint64_t d0=word(a+length)^word(b+length);
		uint64_t d1=word(a+length+8)^word(b+length+8);
		uint64_t d2=word(a+length+16)^word(b+length+16);
		uint64_t d3=word(a+length+24)^word(b+length+24);
		uint64_t d4=word(a+length+32)^word(b+length+32);
		uint64_t d5=word(a+length+40)^word(b+length+40);
		uint64_t d6=word(a+length+48)^word(b+length+48);
		uint64_t d7=word(a+length+56)^word(b+length+56);
		if ((d0|d1|d2|d3|d4|d5|d6|d7)!=0) return length+first_difference(a+length,b+length);
#endif
		length+=64;
	}
	while (length+8<=limit) {
		uint64_t difference=word(a+length)^word(b+length);
		if (difference) return length+(__builtin_ctzll(difference)>>3);
		length+=8;
	}
	while (length<limit && a[length]==b[length]) ++length;
	return length;
}
