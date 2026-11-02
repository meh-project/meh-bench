#include <errno.h>
#include <inttypes.h>
#include <libproc.h>
#include <mach/mach.h>
#include <signal.h>
#include <spawn.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>
#include <sys/resource.h>
#include <sys/wait.h>
#include <time.h>
#include <unistd.h>

extern char **environ;
static volatile sig_atomic_t owned_group;

static void interrupted(int sig)
{
	if (owned_group > 0)
		kill(-(pid_t)owned_group, SIGKILL);
	_exit(128 + sig);
}

static uint64_t now_ns(void)
{
	struct timespec t;
	if (clock_gettime(CLOCK_MONOTONIC, &t)) {
		perror("clock_gettime");
		exit(125);
	}
	return (uint64_t)t.tv_sec * 1000000000 + (uint64_t)t.tv_nsec;
}

static int pulse(size_t bytes)
{
	if (!bytes)
		return 0;
	void *p = mmap(NULL, bytes, PROT_READ | PROT_WRITE, MAP_PRIVATE | MAP_ANON, -1, 0);
	if (p == MAP_FAILED) {
		perror("mmap pulse");
		return 1;
	}
	long page = sysconf(_SC_PAGESIZE);
	if (page <= 0)
		return 1;
	for (size_t i = 0; i < bytes; i += (size_t)page)
		((volatile unsigned char *)p)[i] = 1;
	if (munmap(p, bytes)) {
		perror("munmap pulse");
		return 1;
	}
	return 0;
}

static int finish_control(int code, useconds_t hold)
{
	/* The large pulse is already freed: a periodic current-RSS reader may miss
	 * it, but a kernel-maintained peak remains available throughout this hold. */
	usleep(hold);
	mach_task_basic_info_data_t info;
	mach_msg_type_number_t count = MACH_TASK_BASIC_INFO_COUNT;
	kern_return_t k = task_info(mach_task_self(), MACH_TASK_BASIC_INFO, (task_info_t)&info, &count);
	if (k != KERN_SUCCESS) {
		fprintf(stderr, "control task_info: %s\n", mach_error_string(k));
		return 125;
	}
	printf("self_peak_rss_bytes=%" PRIu64 "\n", (uint64_t)info.resident_size_max);
	fflush(stdout);
	_exit(code);
}

static int control(int argc, char **argv)
{
	if (argc != 5)
		return 2;
	size_t bytes = (size_t)strtoull(argv[2], NULL, 10);
	size_t child_bytes = (size_t)strtoull(argv[3], NULL, 10);
	int code = atoi(argv[4]);
	if (pulse(bytes))
		return 125;
	if (child_bytes) {
		pid_t child = fork();
		if (child < 0) {
			perror("fork control");
			return 125;
		}
		if (child == 0)
			_exit(pulse(child_bytes) ? 125 : 0);
		int status;
		if (waitpid(child, &status, 0) != child || !WIFEXITED(status) || WEXITSTATUS(status))
			return 125;
	}
	return finish_control(code, 400000);
}

int main(int argc, char **argv)
{
	if (argc > 1 && !strcmp(argv[1], "--control"))
		return control(argc, argv);
	if (argc > 1 && !strcmp(argv[1], "--teardown-control")) {
		long page = sysconf(_SC_PAGESIZE);
		if (page <= 0)
			return 125;
		for (int i = 0; i < 512; i++) {
			void *p = mmap(NULL, (size_t)page * 2, PROT_NONE, MAP_PRIVATE | MAP_ANON, -1, 0);
			if (p == MAP_FAILED || mprotect(p, (size_t)page, PROT_READ | PROT_WRITE))
				return 125;
			((volatile unsigned char *)p)[0] = 1;
		}
		/* Leave many guarded regions for kernel process teardown, as the
		 * compiler does when its raw arenas remain mapped at explicit exit. */
		return finish_control(0, 100000);
	}
	if (argc < 5 || strcmp(argv[3], "--")) {
		fprintf(stderr, "usage: observe SUMMARY RAW -- COMMAND [ARGS...]\n");
		return 2;
	}
	FILE *summary = fopen(argv[1], "w");
	FILE *raw = fopen(argv[2], "w");
	if (!summary || !raw) {
		perror("open output");
		return 125;
	}
	struct sigaction sa = {0};
	sa.sa_handler = interrupted;
	sigaction(SIGTERM, &sa, NULL);
	sigaction(SIGINT, &sa, NULL);
	posix_spawnattr_t attr;
	int error = posix_spawnattr_init(&attr);
	if (error) {
		fprintf(stderr, "spawn attributes: %s\n", strerror(error));
		return 125;
	}
	if (!error)
		error = posix_spawnattr_setpgroup(&attr, 0);
	if (!error)
		error = posix_spawnattr_setflags(&attr, POSIX_SPAWN_SETPGROUP);
	pid_t child = 0;
	uint64_t started = now_ns();
	if (!error)
		error = posix_spawnp(&child, argv[4], NULL, &attr, &argv[4], environ);
	posix_spawnattr_destroy(&attr);
	if (error) {
		fprintf(stderr, "spawn: %s\n", strerror(error));
		return 125;
	}
	owned_group = child;
	mach_port_t name = MACH_PORT_NULL;
	kern_return_t k = task_name_for_pid(mach_task_self(), child, &name);
	if (k != KERN_SUCCESS) {
		fprintf(stderr, "task_name_for_pid: %s\n", mach_error_string(k));
		goto fail;
	}
	fprintf(raw, "elapsed_ns\troot_rss_bytes\troot_kernel_peak_rss_bytes\troot_kernel_peak_footprint_bytes\n");
	uint64_t peak = 0, sampled = 0, footprint = 0, samples = 0, end_retries = 0;
	for (;;) {
		siginfo_t done = {0};
		if (waitid(P_PID, child, &done, WEXITED | WNOHANG | WNOWAIT)) {
			perror("waitid");
			goto fail;
		}
		if (done.si_pid == child)
			break;
		mach_task_basic_info_data_t info;
		mach_msg_type_number_t count = MACH_TASK_BASIC_INFO_COUNT;
		k = task_info(name, MACH_TASK_BASIC_INFO, (task_info_t)&info, &count);
		struct rusage_info_v4 usage = {0};
		int proc_error = proc_pid_rusage(child, RUSAGE_INFO_V4, (rusage_info_t *)&usage);
		if (k != KERN_SUCCESS || proc_error) {
			/* Mach task teardown precedes POSIX exit notification. Accept only a
			 * confirmed exit after valid observations, never a live query failure. */
			if (samples &&
				(k == KERN_INVALID_ARGUMENT || k == MACH_SEND_INVALID_DEST || (proc_error && errno == ESRCH))) {
				for (int retry = 0; retry < 50; retry++) {
					memset(&done, 0, sizeof(done));
					if (waitid(P_PID, child, &done, WEXITED | WNOHANG | WNOWAIT)) {
						perror("waitid end");
						goto fail;
					}
					end_retries++;
					if (done.si_pid == child)
						goto observed_exit;
					struct timespec end_delay = {0, 10000000};
					nanosleep(&end_delay, NULL);
				}
			}
			fprintf(stderr, "peak query while child remains live: task=%s proc=%d errno=%d\n", mach_error_string(k),
					proc_error, errno);
			goto fail;
		}
		if (info.resident_size_max > peak)
			peak = info.resident_size_max;
		if (info.resident_size > sampled)
			sampled = info.resident_size;
		if (usage.ri_lifetime_max_phys_footprint > footprint)
			footprint = usage.ri_lifetime_max_phys_footprint;
		fprintf(raw, "%" PRIu64 "\t%" PRIu64 "\t%" PRIu64 "\t%" PRIu64 "\n", now_ns() - started,
				(uint64_t)info.resident_size, (uint64_t)info.resident_size_max, usage.ri_lifetime_max_phys_footprint);
		samples++;
		struct timespec delay = {0, 10000000};
		while (nanosleep(&delay, &delay) && errno == EINTR) {
		}
	}
observed_exit:;
	int status;
	struct rusage job;
	if (wait4(child, &status, 0, &job) != child) {
		perror("wait4");
		goto fail;
	}
	owned_group = 0;
	mach_port_deallocate(mach_task_self(), name);
	if (!samples || !peak || !footprint) {
		fprintf(stderr, "no valid root peak observations\n");
		return 125;
	}
	int code = WIFEXITED(status) ? WEXITSTATUS(status) : 128 + WTERMSIG(status);
	fprintf(summary,
			"root_pid\tsamples\tkernel_peak_rss_bytes\tsampled_peak_rss_bytes\tkernel_peak_footprint_bytes\twait4_peak_"
			"rss_bytes\texit_status\tend_query_retries\n%d\t%" PRIu64 "\t%" PRIu64 "\t%" PRIu64 "\t%" PRIu64
			"\t%ld\t%d\t%" PRIu64 "\n",
			child, samples, peak, sampled, footprint, job.ru_maxrss, code, end_retries);
	if (fclose(summary) || fclose(raw)) {
		perror("close output");
		return 125;
	}
	return code;
fail:
	kill(-child, SIGKILL);
	waitpid(child, NULL, 0);
	owned_group = 0;
	if (name != MACH_PORT_NULL)
		mach_port_deallocate(mach_task_self(), name);
	return 125;
}
