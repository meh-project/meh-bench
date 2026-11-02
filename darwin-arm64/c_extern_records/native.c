#include "meh_bridge.h"
#include <string.h>

ForeignManaged cRecordManaged(ForeignManaged value)
{
	return value;
}

ForeignOne cRecordOne(ForeignOne value)
{
	value.value += 100;
	return value;
}

ForeignTwo cRecordTwo(ForeignTwo value)
{
	value.left += 10;
	value.right += 20;
	return value;
}

ForeignTwo cRecordAround(int64_t before, ForeignTwo value, int64_t after)
{
	value.left += before;
	value.right += after;
	return value;
}

ForeignTwo cRecordSix(int64_t a, int64_t b, int64_t c, int64_t d,
	int64_t e, int64_t f, ForeignTwo value, int64_t tail)
{
	value.left += a + b + c + d + e + f + tail;
	value.right += f;
	return value;
}

ForeignTwo cRecordSeven(int64_t a, int64_t b, int64_t c, int64_t d,
	int64_t e, int64_t f, int64_t g, ForeignTwo value, int64_t tail)
{
	value.left += a + b + c + d + e + f + g + tail;
	value.right += g;
	return value;
}

ForeignTwo cRecordStack(int64_t a, int64_t b, int64_t c, int64_t d,
	int64_t e, int64_t f, int64_t g, int64_t h, ForeignOne one,
	int64_t middle, ForeignTwo two, int64_t tail)
{
	ForeignTwo result;
	result.left = a + b + c + d + e + f + g + h + one.value + middle + two.left + tail;
	result.right = two.right + one.value + h;
	return result;
}

ForeignTwo cRecordText(char *text, int64_t before, ForeignTwo value, int64_t after)
{
	value.left += (int64_t)strlen(text) + before;
	value.right += after;
	return value;
}

ForeignTwo cRecordFloat(double before, ForeignTwo value, double after)
{
	value.left += (int64_t)before;
	value.right += (int64_t)after;
	return value;
}

ForeignUnsigned cRecordUnsigned(ForeignUnsigned value)
{
	value.high += 1;
	value.maximum -= 1;
	return value;
}

ForeignChannel cRecordChannel(ForeignChannel value)
{
	return value;
}

ForeignNestedChannel cRecordNestedChannel(ForeignNestedChannel value)
{
	return value;
}
