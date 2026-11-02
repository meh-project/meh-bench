#include "meh_bridge.h"

NarrowOne cNarrowOne(NarrowOne value)
{
	value.value += 1;
	return value;
}

NarrowTwo cNarrowTwo(NarrowTwo value)
{
	value.signedValue += 1;
	value.unsignedValue -= 1;
	return value;
}

int64_t cNarrowValidate(NarrowEight value)
{
	return value.s8 == -128 && value.u8 == 255 &&
		value.s16 == -32768 && value.u16 == 65535 &&
		value.s32 == -2147483648LL && value.u32 == UINT64_C(4294967295) &&
		value.s64 == INT64_MIN && value.u64 == UINT64_MAX;
}

NarrowEight cNarrowRoundTrip(NarrowEight value)
{
	return value;
}

NarrowEight cNarrowBoundaries(NarrowEight value)
{
	value.s8 = 127;
	value.u8 = 0;
	value.s16 = 32767;
	value.u16 = 0;
	value.s32 = 2147483647;
	value.u32 = 0;
	value.s64 = INT64_MAX;
	value.u64 = 0;
	return value;
}

NarrowTwo cNarrowPairSpill(int64_t a, int64_t b, int64_t c, int64_t d,
	int64_t e, int64_t f, int64_t g, NarrowTwo value, int64_t tail)
{
	value.signedValue += a + b + c + d + e + f + g + tail;
	value.unsignedValue += (uint64_t)g;
	return value;
}

int64_t cNarrowWideStack(int64_t a, int64_t b, int64_t c, int64_t d,
	int64_t e, int64_t f, int64_t g, NarrowEight value, int64_t tail)
{
	return a == 1 && b == 2 && c == 3 && d == 4 && e == 5 && f == 6 && g == 7 && tail == 8 &&
		value.s8 == -128 && value.u8 == 255 && value.s16 == -32768 && value.u16 == 65535 &&
		value.s32 == -2147483648LL && value.u32 == UINT64_C(4294967295) &&
		value.s64 == INT64_MIN && value.u64 == UINT64_MAX;
}
