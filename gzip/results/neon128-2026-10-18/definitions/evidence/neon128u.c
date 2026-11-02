#define MATCH_NEON 1
#define MATCH_UNROLL 1
#include <stdint.h>
#include <string.h>
#include <arm_neon.h>

#ifndef MATCH_NEON
#define MATCH_NEON 1
#endif

static inline uint64_t load64(const uint8_t *p)
{
	uint64_t value;
	memcpy(&value, p, sizeof(value));
	return value;
}

// The input is immutable; overlapping candidate and current ranges are valid.
__attribute__((weak)) int64_t dfdeflateMatchLenRaw(uint64_t address, int64_t position,
	int64_t candidate, int64_t limit)
{
	const uint8_t *a = (const uint8_t *)(uintptr_t)address + position;
	const uint8_t *b = (const uint8_t *)(uintptr_t)address + candidate;
	int64_t length = 0;
#if MATCH_NEON
#if MATCH_UNROLL
	while (length + 64 <= limit) {
#define VECTOR(offset) do { \
		uint8x16_t equal = vceqq_u8(vld1q_u8(a + length + (offset)), vld1q_u8(b + length + (offset))); \
		uint8x8_t packed = vshrn_n_u16(vreinterpretq_u16_u8(equal), 4); \
		uint64_t mask = vget_lane_u64(vreinterpret_u64_u8(packed), 0); \
		if (mask != UINT64_MAX) return length + (offset) + (__builtin_ctzll(~mask) >> 2); \
	} while (0)
		VECTOR(0); VECTOR(16); VECTOR(32); VECTOR(48);
#undef VECTOR
		length += 64;
	}
#endif
	while (length + 16 <= limit) {
		uint8x16_t equal = vceqq_u8(vld1q_u8(a + length), vld1q_u8(b + length));
		// Pack each byte equality into four bits, in input order. The first
		// zero nibble identifies the first mismatch without a scalar rescan.
		uint8x8_t packed = vshrn_n_u16(vreinterpretq_u16_u8(equal), 4);
		uint64_t mask = vget_lane_u64(vreinterpret_u64_u8(packed), 0);
		if (mask != UINT64_MAX)
			return length + (__builtin_ctzll(~mask) >> 2);
		length += 16;
	}
#else
	while (length + 64 <= limit) {
#define WORD(offset) do { \
		uint64_t difference = load64(a + length + (offset)) ^ load64(b + length + (offset)); \
		if (difference) return length + (offset) + (__builtin_ctzll(difference) >> 3); \
	} while (0)
		WORD(0); WORD(8); WORD(16); WORD(24);
		WORD(32); WORD(40); WORD(48); WORD(56);
#undef WORD
		length += 64;
	}
#endif
	while (length + 8 <= limit) {
		uint64_t difference = load64(a + length) ^ load64(b + length);
		if (difference) return length + (__builtin_ctzll(difference) >> 3);
		length += 8;
	}
	while (length < limit && a[length] == b[length]) ++length;
	return length;
}
