// Diagnostic hooks for an isolated runtime copy, never ordinary benchmarks.
#include <stdatomic.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <time.h>

#if defined(__APPLE__)
// Match libc++'s steady clock: Darwin's MONOTONIC clock loses sub-us detail.
#define ProbeClock CLOCK_MONOTONIC_RAW
#define ProbeClockName "CLOCK_MONOTONIC_RAW"
#else
#define ProbeClock CLOCK_MONOTONIC
#define ProbeClockName "CLOCK_MONOTONIC"
#endif

enum { ProbeCapacity = 512, ProbeKinds = 7 };
_Static_assert(ATOMIC_LLONG_LOCK_FREE == 2 && ATOMIC_LONG_LOCK_FREE == 2 &&
	ATOMIC_POINTER_LOCK_FREE == 2, "lock profiling requires lock-free native atomics");
typedef struct __attribute__((aligned(64))) {
	_Atomic uintptr_t key;
	_Atomic uint64_t kind;
	// Waiters look up the immutable identity before acquiring the real lock.
	// Keep their reads off the cache line updated by its current owner.
	_Alignas(64) _Atomic uint64_t acquisitions;
	_Atomic uint64_t failures, polls;
	_Atomic uint64_t waits, wait_total, wait_max;
	_Atomic uint64_t holds, hold_total, hold_max, hold_start;
} Probe;
static Probe probes[ProbeCapacity];
static uint64_t rate;
static uint64_t clock_resolution;
static _Atomic uint64_t untracked, clock_errors;
static _Thread_local uint64_t sequence[ProbeKinds];
static const char *const names[] = { "state", "wake", "arena", "slab", "pool", "stats", "other" };

static uint64_t now_ns(void)
{
	struct timespec value;
	if (clock_gettime(ProbeClock, &value) != 0) {
		atomic_fetch_add_explicit(&clock_errors, 1, memory_order_relaxed);
		return 0;
	}
	return (uint64_t)value.tv_sec * 1000000000 + (uint64_t)value.tv_nsec;
}

static Probe *find_probe(uintptr_t key, int kind)
{
	unsigned first = (unsigned)((key >> 4) ^ (key >> 13)) % ProbeCapacity;
	for (unsigned step = 0; step < ProbeCapacity; ++step) {
		Probe *probe = &probes[(first + step) % ProbeCapacity];
		uintptr_t found = atomic_load_explicit(&probe->key, memory_order_relaxed);
		if (!found && kind >= 0) {
			atomic_compare_exchange_strong_explicit(&probe->key, &found, key,
				memory_order_relaxed, memory_order_relaxed);
			if (!found) found = key;
		}
		if (found == key) {
			if (kind >= 0 && atomic_load_explicit(&probe->kind, memory_order_relaxed) != (uint64_t)kind)
				atomic_store_explicit(&probe->kind, (uint64_t)kind, memory_order_relaxed);
			return probe;
		}
		if (!found) break;
	}
	atomic_fetch_add_explicit(&untracked, 1, memory_order_relaxed);
	return NULL;
}

static void maximum(_Atomic uint64_t *address, uint64_t value)
{
	uint64_t previous = atomic_load_explicit(address, memory_order_relaxed);
	while (previous < value && !atomic_compare_exchange_weak_explicit(address,
		&previous, value, memory_order_relaxed, memory_order_relaxed)) {}
}

uint64_t meh_lock_probe_begin(uint64_t lock, int64_t kind)
{
	if (!rate || !lock || kind < 0 || kind >= ProbeKinds) return 0;
	if (!find_probe((uintptr_t)lock, (int)kind)) return 0;
	// Hash the counter to avoid aliasing periodic events such as registry
	// doubling. The TLS address gives native threads different selections.
	uint64_t draw = sequence[kind]++ + UINT64_C(0x9e3779b97f4a7c15);
	draw ^= (uintptr_t)&sequence[0];
	draw = (draw ^ (draw >> 30)) * UINT64_C(0xbf58476d1ce4e5b9);
	draw = (draw ^ (draw >> 27)) * UINT64_C(0x94d049bb133111eb);
	draw ^= draw >> 31;
	if (draw % rate != 0) return 0;
	return now_ns();
}

void meh_lock_probe_acquired(uint64_t lock, uint64_t started, int64_t failures, int64_t polls)
{
	if (!rate || !lock) return;
	uint64_t acquired = started ? now_ns() : 0;
	Probe *probe = find_probe((uintptr_t)lock, -1);
	if (!probe) return;
	atomic_fetch_add_explicit(&probe->acquisitions, 1, memory_order_relaxed);
	atomic_fetch_add_explicit(&probe->failures, (uint64_t)failures, memory_order_relaxed);
	atomic_fetch_add_explicit(&probe->polls, (uint64_t)polls, memory_order_relaxed);
	if (acquired && acquired >= started) {
		uint64_t waited = acquired - started;
		atomic_fetch_add_explicit(&probe->waits, 1, memory_order_relaxed);
		atomic_fetch_add_explicit(&probe->wait_total, waited, memory_order_relaxed);
		maximum(&probe->wait_max, waited);
		// The measured lock serialises this timestamp, including distinct scope
		// locks in the same category. Addresses are tracked individually.
		atomic_store_explicit(&probe->hold_start, now_ns(), memory_order_relaxed);
	} else atomic_store_explicit(&probe->hold_start, 0, memory_order_relaxed);
}

void meh_lock_probe_releasing(uint64_t lock)
{
	if (!rate || !lock) return;
	Probe *probe = find_probe((uintptr_t)lock, -1);
	if (!probe) return;
	uint64_t started = atomic_exchange_explicit(&probe->hold_start, 0, memory_order_relaxed);
	if (!started) return;
	uint64_t finished = now_ns();
	if (!finished || finished < started) return;
	uint64_t held = finished - started;
	atomic_fetch_add_explicit(&probe->holds, 1, memory_order_relaxed);
	atomic_fetch_add_explicit(&probe->hold_total, held, memory_order_relaxed);
	maximum(&probe->hold_max, held);
}

__attribute__((constructor)) static void initialise(void)
{
	const char *value = getenv("MEH_CORO_LOCK_PROFILE_RATE");
	if (!value || !*value) return;
	char *end;
	unsigned long long parsed = strtoull(value, &end, 10);
	if (*end || parsed < 1 || parsed > 1000000) {
		fputs("lock probe: rate must be 1..1000000\n", stderr);
		exit(2);
	}
	rate = (uint64_t)parsed;
	struct timespec resolution;
	if (clock_getres(ProbeClock, &resolution) != 0) {
		atomic_fetch_add_explicit(&clock_errors, 1, memory_order_relaxed);
	} else clock_resolution = (uint64_t)resolution.tv_sec * 1000000000 + (uint64_t)resolution.tv_nsec;
}

__attribute__((destructor)) static void report(void)
{
	if (!rate) return;
	fprintf(stderr, "MEHLOCKPROFILE 2\nclock_source %s\nclock_resolution_ns %llu\nrate %llu\nuntracked_hook_calls %llu\nclock_errors %llu\n",
		ProbeClockName, (unsigned long long)clock_resolution,
		(unsigned long long)rate, (unsigned long long)atomic_load(&untracked),
		(unsigned long long)atomic_load(&clock_errors));
	unsigned records = 0;
	for (unsigned i = 0; i < ProbeCapacity; ++i) {
		Probe *p = &probes[i];
		uintptr_t key = atomic_load(&p->key);
		if (!key) continue;
		++records;
		uint64_t kind = atomic_load(&p->kind);
		fprintf(stderr, "lock %llx kind=%s acquisitions=%llu failures=%llu polls=%llu wait_samples=%llu wait_ns=%llu wait_max_ns=%llu hold_samples=%llu hold_ns=%llu hold_max_ns=%llu\n",
			(unsigned long long)key, names[kind < ProbeKinds ? kind : ProbeKinds - 1],
			(unsigned long long)atomic_load(&p->acquisitions), (unsigned long long)atomic_load(&p->failures),
			(unsigned long long)atomic_load(&p->polls), (unsigned long long)atomic_load(&p->waits),
			(unsigned long long)atomic_load(&p->wait_total), (unsigned long long)atomic_load(&p->wait_max),
			(unsigned long long)atomic_load(&p->holds), (unsigned long long)atomic_load(&p->hold_total),
			(unsigned long long)atomic_load(&p->hold_max));
	}
	fprintf(stderr, "end %u\n", records);
}
