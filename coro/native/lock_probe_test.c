#include <pthread.h>
#include <stdint.h>

extern uint64_t meh_lock_probe_begin(uint64_t lock, int64_t kind);
extern void meh_lock_probe_acquired(uint64_t lock, uint64_t started, int64_t failures, int64_t polls);
extern void meh_lock_probe_releasing(uint64_t lock);
static pthread_mutex_t mutex = PTHREAD_MUTEX_INITIALIZER;
static unsigned counter;

static void *worker(void *unused)
{
	(void)unused;
	uint64_t lock = (uint64_t)(uintptr_t)&mutex;
	for (unsigned i = 0; i < 10000; ++i) {
		uint64_t started = meh_lock_probe_begin(lock, 0);
		if (pthread_mutex_lock(&mutex)) return (void *)1;
		meh_lock_probe_acquired(lock, started, 0, 0);
		++counter;
		meh_lock_probe_releasing(lock);
		if (pthread_mutex_unlock(&mutex)) return (void *)1;
	}
	return 0;
}

int main(void)
{
	pthread_t threads[4];
	for (unsigned i = 0; i < 4; ++i) if (pthread_create(&threads[i], 0, worker, 0)) return 1;
	for (unsigned i = 0; i < 4; ++i) {
		void *result;
		if (pthread_join(threads[i], &result) || result) return 2;
	}
	return counter == 40000 ? 0 : 3;
}
