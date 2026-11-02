#include <stddef.h>
#include <stdint.h>
#include <string.h>

struct FunctionValue { void *object; void *table; };
struct CaptureShadow { uint32_t refs; uint32_t padding; int64_t captured; };
_Static_assert(offsetof(struct CaptureShadow, captured) == 8, "canonical capture slot");
_Static_assert(sizeof(struct CaptureShadow) == 16, "canonical capture extent");

int64_t inspectCapture(struct FunctionValue value)
{
	if (value.object == NULL || value.table == NULL) return 1;
	int64_t captured;
	memcpy(&captured, (const unsigned char *)value.object + 8, sizeof captured);
	return captured == -1 ? 0 : 2;
}
