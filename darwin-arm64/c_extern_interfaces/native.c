#include <stdint.h>
#include <string.h>
#include "meh_bridge.h"
extern void meh_retain(int64_t value);

int64_t cInterfaceCheck(meh_interface value)
{
	if (value.data == NULL && value.itab == NULL) return 0;
	return value.data != NULL && value.itab != NULL ? 37 : -1;
}

int64_t cInterfaceCheckMany(int64_t a, int64_t b, int64_t c, int64_t d, int64_t e, int64_t f, int64_t g, meh_interface value)
{
	return (value.data != NULL && value.itab != NULL ? 37 : -1) + a + b + c + d + e + f + g;
}

double cInterfaceMixed(double first, meh_interface value, double last, int64_t count)
{
	return first + last + (double)count + (value.data != NULL && value.itab != NULL ? 3.0 : -1000.0);
}

meh_interface cInterfaceEcho(meh_interface value)
{
	if (value.data) meh_retain((int64_t)value.data);
	return value;
}

void cInterfacePair(meh_interface value, meh_ret_cInterfacePair *out)
{
	if (value.data) meh_retain((int64_t)value.data);
	out->f0 = value;
	out->f1 = 77;
}

meh_interface cInterfaceAfterString(char *text, meh_interface value)
{
	if (text && text[0] != '\0' && value.data) meh_retain((int64_t)value.data);
	return value;
}

meh_interface cInterfaceAfterLarge(BareLargeRecord record, meh_interface value)
{
	if (record.text != NULL && record.text->length > 0 && value.data) meh_retain((int64_t)value.data);
	return value;
}

meh_interface cAnyEcho(meh_interface value)
{
	if (value.data != NULL) meh_retain((int64_t)value.data);
	return value;
}
