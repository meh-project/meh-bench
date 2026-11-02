#include "meh_bridge.h"
#include <string.h>

Hfa32One cHfa32One(Hfa32One value)
{
	value.a += 0.5f;
	return value;
}

Hfa32Two cHfa32Two(Hfa32Two value)
{
	value.a += 1.0f;
	value.b += 2.0f;
	return value;
}

Hfa32Three cHfa32Three(Hfa32Three value)
{
	value.a += 1.0f;
	value.b += 2.0f;
	value.c += 3.0f;
	return value;
}

Hfa32Four cHfa32Four(Hfa32Four value)
{
	value.a += 1.0f;
	value.b += 2.0f;
	value.c += 3.0f;
	value.d += 4.0f;
	return value;
}

Hfa64One cHfa64One(Hfa64One value)
{
	value.a += 0.25;
	return value;
}

Hfa64Two cHfa64Two(Hfa64Two value)
{
	value.a += 0.5;
	value.b += 0.5;
	return value;
}

Hfa64Three cHfa64Three(Hfa64Three value)
{
	value.a += 0.25;
	value.b += 0.5;
	value.c += 0.75;
	return value;
}

Hfa64Four cHfa64Four(Hfa64Four value)
{
	value.a += 0.5;
	value.b += 1.0;
	value.c += 1.5;
	value.d += 2.0;
	return value;
}

HfaMixedFields cHfaMixedFields(HfaMixedFields value)
{
	value.a += 0.25;
	value.b += 0.5;
	value.c += 0.75;
	value.d += 1.0;
	return value;
}

Hfa64Two cHfaMixed(int64_t before, double scalar, Hfa64Two value,
	uint64_t middle, double ratio, int64_t after)
{
	value.a += (double)before + (double)middle + (double)ratio;
	value.b += scalar + (double)ratio + (double)after;
	return value;
}

double cHfaSpill(double a, double b, double c, double d, double e,
	double f, double g, Hfa64Two value, double tail)
{
	return a + b + c + d + e + f + g + value.a * 10.0 + value.b * 100.0 + tail * 1000.0;
}

Hfa64Four cHfaMany(Hfa64Four a, Hfa64Four b, Hfa64Four c,
	Hfa64Four d, Hfa64Four e, Hfa64Four f)
{
	Hfa64Four result;
	result.a = a.a + b.a + c.a + d.a + e.a + f.a;
	result.b = a.b + b.b + c.b + d.b + e.b + f.b;
	result.c = a.c + b.c + c.c + d.c + e.c + f.c;
	result.d = a.d + b.d + c.d + d.d + e.d + f.d;
	return result;
}

Hfa64Four cHfaLargeInteger(Hfa64Four value, int64_t marker)
{
	value.a += (double)marker;
	value.b += (double)marker;
	value.c += (double)marker;
	value.d += (double)marker;
	return value;
}

Hfa64Four cHfaOwnedString(HfaLargeArgs value, char *text)
{
	Hfa64Four result;
	int64_t length = (int64_t)strlen(text);
	result.a = (double)value.first + (double)length;
	result.b = (double)value.second + (double)length * 2.0;
	result.c = (double)value.third + (double)length * 3.0;
	result.d = (double)value.first + (double)value.second + (double)value.third + (double)length;
	return result;
}
