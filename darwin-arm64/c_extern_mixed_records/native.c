#include "meh_bridge.h"

MixedIntFloat cMixedIntFloat(MixedIntFloat value)
{
	value.integer += 10;
	value.floating += 2.0;
	return value;
}

MixedFloatInt cMixedFloatInt(MixedFloatInt value)
{
	value.floating += 1.0;
	value.integer += 20;
	return value;
}

MixedThree cMixedThree(MixedThree value)
{
	value.signedValue += 10;
	value.floating += 1.5;
	value.unsignedValue -= 100;
	return value;
}

MixedFive cMixedFive(MixedFive value)
{
	value.signedValue += 23;
	value.floatingA += 2.0;
	value.unsignedValue -= 50;
	value.integer -= 3;
	value.floatingB += 1.0;
	return value;
}

FiveFloats cFiveFloats(FiveFloats value)
{
	value.a += 1.0;
	value.b += 2.0;
	value.c += 3.0;
	value.d += 4.0;
	value.e += 5.0;
	return value;
}

int64_t cMixedPairSpill(int64_t a, int64_t b, int64_t c, int64_t d,
	int64_t e, int64_t f, int64_t g, MixedIntFloat value,
	int64_t tail, double ratio)
{
	return a + b + c + d + e + f + g + value.integer +
		(int64_t)(value.floating * 10.0) + tail + (int64_t)(ratio * 10.0);
}
