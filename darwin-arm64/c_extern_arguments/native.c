#include "meh_bridge.h"
#include <string.h>

int64_t foreignPacked(int64_t a, int64_t b, int64_t c, int64_t d,
	int64_t e, int64_t f, int64_t g, int64_t h,
	bool first, bool second, bool third, bool last)
{
	return a + b + c + d + e + f + g + h + first + 2 * second + 4 * third + 8 * last;
}

int64_t foreignPointer(int64_t a, int64_t b, int64_t c, int64_t d,
	int64_t e, int64_t f, int64_t g, int64_t h, bool first, bool last, char *text)
{
	if (!text) return -1;
	return a + b + c + d + e + f + g + h + 100 * first + 1000 * last + strlen(text);
}

double foreignMixed(int64_t a, int64_t b, int64_t c, int64_t d,
	int64_t e, int64_t f, int64_t g, int64_t h,
	double p, double q, double r, double s, double t, double u, double v, double w, double x,
	bool first, bool last, int64_t number, bool tail)
{
	return a + b + c + d + e + f + g + h + p + q + r + s + t + u + v + w + x +
		100 * first + 1000 * last + number + 10000 * tail;
}

void foreignTuple(int64_t a, int64_t b, int64_t c, int64_t d,
	int64_t e, int64_t f, int64_t g, int64_t h,
	bool first, bool last, bool fail, char *text, meh_ret_foreignTuple *out)
{
	out->f0 = text + 1;
	out->f1 = first && !last;
	out->f2 = a + b + c + d + e + f + g + h + strlen(text);
	out->f3 = 3.25;
	out->f4 = fail ? text + 2 : NULL;
}

void foreignBits(int64_t a, int64_t b, int64_t c, int64_t d,
	int64_t e, int64_t f, int64_t g, int64_t h,
	bool first, bool second, bool third, bool fourth, bool fifth, meh_ret_foreignBits *out)
{
	out->f0 = first && !second && third && !fourth && fifth;
	out->f1 = a + b + c + d + e + f + g + h + first + 2 * second + 4 * third + 8 * fourth + 16 * fifth;
}
