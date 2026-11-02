#include <stdint.h>
#include <string.h>

struct StringPair { const char *text; const char *failure; };

void cStringPair(const char *value, int64_t fail, struct StringPair *out)
{
	out->text = value + 1;
	out->failure = fail ? value + 2 : NULL;
}

double cStringMeasure(const char *value)
{
	return (double)strlen(value) + 0.25;
}

int64_t cStringNine(const char *a, const char *b, const char *c,
	const char *d, const char *e, const char *f, const char *g,
	const char *h, const char *i)
{
	return (int64_t)(strlen(a) + strlen(b) + strlen(c) + strlen(d) +
		strlen(e) + strlen(f) + strlen(g) + strlen(h) + strlen(i));
}

void cStringTouch(const char *value)
{
	(void)value;
}
