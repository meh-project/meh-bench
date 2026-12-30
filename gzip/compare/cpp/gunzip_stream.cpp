// gunzip-stream times source reads and zlib gzip decoding while discarding
// output. Opening and closing the source file descriptor are outside the
// timed interval; reader initialisation is inside to match Meh and Go.
#include <zlib.h>

#include <chrono>
#include <cstdio>
#include <fcntl.h>
#include <sys/resource.h>
#include <unistd.h>

int main(int argc, char **argv) {
	if (argc != 2) return 2;
	int fd = open(argv[1], O_RDONLY);
	if (fd < 0) return 1;
	auto start = std::chrono::steady_clock::now();
	gzFile input = gzdopen(fd, "rb");
	if (input == nullptr) {
		close(fd);
		return 1;
	}
	char buffer[65536];
	long long total = 0;
	int count;
	while ((count = gzread(input, buffer, sizeof buffer)) > 0) total += count;
	auto elapsed = std::chrono::duration_cast<std::chrono::nanoseconds>(std::chrono::steady_clock::now() - start).count();
	if (count < 0 || gzclose(input) != Z_OK) return 1;
	struct rusage usage {};
	getrusage(RUSAGE_SELF, &usage);
	long long rss = static_cast<long long>(usage.ru_maxrss);
#if !defined(__APPLE__)
	rss *= 1024;
#endif
	std::fprintf(stderr, "bench_time_ns %lld\n", static_cast<long long>(elapsed));
	std::fprintf(stderr, "bench_peak_rss_bytes %lld\n", rss);
	std::printf("%lld\n", total);
	return 0;
}
