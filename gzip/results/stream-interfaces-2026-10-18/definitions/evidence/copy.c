#include <stdint.h>
#include <string.h>

void auditMemoryCopy(uint64_t dst, uint64_t src, int64_t count) {
	memcpy((void *)(uintptr_t)dst, (const void *)(uintptr_t)src, (size_t)count);
}
