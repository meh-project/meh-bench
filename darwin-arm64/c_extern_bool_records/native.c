#include "meh_bridge.h"
#include <stdbool.h>

BoolOne cBoolOne(BoolOne value)
{
	value.value = !value.value;
	return value;
}

BoolTwo cBoolTwo(BoolTwo value)
{
	value.first = !value.first;
	value.second = !value.second;
	return value;
}

BoolNine cBoolNine(BoolNine value)
{
	value.b0 = !value.b0;
	value.b1 = !value.b1;
	value.b2 = !value.b2;
	value.b3 = !value.b3;
	value.b4 = !value.b4;
	value.b5 = !value.b5;
	value.b6 = !value.b6;
	value.b7 = !value.b7;
	value.b8 = !value.b8;
	return value;
}

BoolSeventeen cBoolSeventeen(BoolSeventeen value)
{
	value.b0 = !value.b0;
	value.b1 = !value.b1;
	value.b2 = !value.b2;
	value.b3 = !value.b3;
	value.b4 = !value.b4;
	value.b5 = !value.b5;
	value.b6 = !value.b6;
	value.b7 = !value.b7;
	value.b8 = !value.b8;
	value.b9 = !value.b9;
	value.b10 = !value.b10;
	value.b11 = !value.b11;
	value.b12 = !value.b12;
	value.b13 = !value.b13;
	value.b14 = !value.b14;
	value.b15 = !value.b15;
	value.b16 = !value.b16;
	return value;
}

BoolMixedInteger cBoolMixedInteger(BoolMixedInteger value)
{
	value.before = !value.before;
	value.value += 10;
	value.after = !value.after;
	return value;
}

BoolMixedNarrow cBoolMixedNarrow(BoolMixedNarrow value)
{
	value.value += 1;
	value.before = !value.before;
	value.fraction += 0.5;
	value.after = !value.after;
	return value;
}

BoolNine cBoolNineSpill(int64_t a, int64_t b, int64_t c, int64_t d,
	int64_t e, int64_t f, int64_t g, BoolNine value, int64_t tail)
{
	bool valid = a == 1 && b == 2 && c == 3 && d == 4 && e == 5 && f == 6 && g == 7 && tail == 8;
	value.b0 = valid ? !value.b0 : true;
	value.b1 = !value.b1;
	value.b2 = !value.b2;
	value.b3 = !value.b3;
	value.b4 = !value.b4;
	value.b5 = !value.b5;
	value.b6 = !value.b6;
	value.b7 = !value.b7;
	value.b8 = !value.b8;
	return value;
}
