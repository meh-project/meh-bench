#include <inttypes.h>
#include <stdint.h>
#include <stdio.h>
#include <time.h>
#include <unistd.h>

static volatile uint64_t result = 1;
static uint64_t now(void) {
	struct timespec value;
	clock_gettime(CLOCK_MONOTONIC, &value);
	return (uint64_t)value.tv_sec * UINT64_C(1000000000) + value.tv_nsec;
}
__attribute__((noinline)) void hot_a(void) {
	for (int i = 0; i < 10000; ++i) result = result * UINT64_C(1664525) + UINT64_C(1013904223);
}
__attribute__((noinline)) void hot_b(void) {
	for (int i = 0; i < 10000; ++i) result = result * UINT64_C(1664525) + UINT64_C(1013904223);
}
__attribute__((noinline, used)) void cold_unused(void) { result = 0; }
__attribute__((noinline)) uint64_t chain_a(void) {
	uint64_t stop = now() + UINT64_C(4000000000), chunks = 0;
	do { hot_a(); ++chunks; } while (now() < stop);
	return chunks;
}
__attribute__((noinline)) uint64_t chain_b(void) {
	uint64_t stop = now() + UINT64_C(2000000000), chunks = 0;
	do { hot_b(); ++chunks; } while (now() < stop);
	return chunks;
}
int main(void) {
	uint64_t a = chain_a(), b = chain_b();
	sleep(1);
	printf("%" PRIu64 " %" PRIu64 " %" PRIu64 "\n", a, b, result);
	return 0;
}
