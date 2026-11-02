#include <pthread.h>
#include <stdatomic.h>
#include <stdint.h>
#include <stdio.h>

enum { Workers = 4, Iterations = 10000 };
static _Atomic uint32_t counter;
static _Atomic int start;
extern int64_t atomicCASForThreads(uint64_t, int64_t, int64_t);

uint64_t casStorage(void)
{
	return (uint64_t)(uintptr_t)&counter;
}

static void *increment(void *argument)
{
	(void)argument;
	while (!atomic_load_explicit(&start, memory_order_acquire)) {}
	for (int i = 0; i < Iterations; i++) {
		int64_t expected = atomic_load_explicit(&counter, memory_order_relaxed);
		for (;;) {
			int64_t observed = atomicCASForThreads(casStorage(), expected, expected + 1);
			if (observed == expected) break;
			expected = observed;
		}
	}
	return NULL;
}

int64_t runContendedCAS(void)
{
	pthread_t threads[Workers];
	int created = 0;
	for (; created < Workers; created++) {
		int error = pthread_create(&threads[created], NULL, increment, NULL);
		if (error) {
			fprintf(stderr, "pthread_create failed: %d\n", error);
			break;
		}
	}
	atomic_store_explicit(&start, 1, memory_order_release);
	int failed = created != Workers;
	for (int i = 0; i < created; i++) {
		int error = pthread_join(threads[i], NULL);
		if (error) {
			fprintf(stderr, "pthread_join failed: %d\n", error);
			failed = 1;
		}
	}
	uint32_t value = atomic_load_explicit(&counter, memory_order_relaxed);
	if (failed || value != Workers * Iterations) {
		fprintf(stderr, "atomic CAS count: %u, expected %d\n", value, Workers * Iterations);
		return 1;
	}
	puts("atomic cas contention ok");
	return 0;
}
