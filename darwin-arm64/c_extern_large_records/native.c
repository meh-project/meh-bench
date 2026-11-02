#include "meh_bridge.h"
#include <string.h>

ForeignThree cLargeThree(ForeignThree value)
{
	value.first += 10;
	value.second += 20;
	value.third += 30;
	return value;
}

ForeignFive cLargeFive(ForeignFive value)
{
	value.first += 10;
	value.second += 20;
	value.third += 30;
	value.fourth += 40;
	value.high += 5;
	return value;
}

ForeignThree cLargeNested(ForeignThree value, int64_t bump)
{
	value.first += bump;
	value.second += bump * 2;
	value.third += bump * 3;
	return value;
}

ForeignFive cLargeStack(int64_t a, int64_t b, int64_t c, int64_t d,
	int64_t e, int64_t f, int64_t g, int64_t h, ForeignFive value, int64_t tail)
{
	value.first += a + b + c + d + e + f + g + h + tail;
	value.second += h;
	value.third += g;
	value.fourth += f;
	value.high += (uint64_t)(a + tail);
	return value;
}

ForeignThree cLargeText(char *text, int64_t before, ForeignThree value, int64_t after)
{
	value.first += (int64_t)strlen(text) + before;
	value.second += before * 2;
	value.third += after * 5;
	return value;
}

ForeignFive cLargeDiscard(ForeignFive value)
{
	value.first += 100;
	value.high += 1;
	return value;
}

double cLargeFloat(ForeignThree value)
{
	return (double)value.first + (double)value.second + (double)value.third + 0.5;
}

void cLargeTuple(ForeignFive value, meh_ret_cLargeTuple *out)
{
	out->f0 = value.first + value.fourth;
	out->f1 = (double)value.first + 0.5;
}
