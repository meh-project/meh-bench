// Compresses a preloaded file into memory with zlib level 6, then writes the
// result after the timed interval.
// Usage: compress <in> <out.gz>
#include <zlib.h>

#include <cstdio>
#include <chrono>
#include <limits>
#include <sys/resource.h>
#include <vector>

int main(int argc, char **argv) {
	if (argc != 3) return 2;
	std::vector<char> data;
	if (FILE *in = std::fopen(argv[1], "rb")) {
		char buf[65536];
		std::size_t n;
		while ((n = std::fread(buf, 1, sizeof buf, in)) > 0)
			data.insert(data.end(), buf, buf + n);
		std::fclose(in);
	} else {
		return 1;
	}
	if (data.size() > std::numeric_limits<uInt>::max()) return 1;
	std::vector<unsigned char> compressed(compressBound(static_cast<uLong>(data.size())) + 18);
	auto start = std::chrono::steady_clock::now();
	z_stream stream {};
	if (deflateInit2(&stream, 6, Z_DEFLATED, 16 + MAX_WBITS, 8, Z_DEFAULT_STRATEGY) != Z_OK) return 1;
	stream.next_in = reinterpret_cast<Bytef *>(data.data());
	stream.avail_in = static_cast<uInt>(data.size());
	stream.next_out = compressed.data();
	stream.avail_out = static_cast<uInt>(compressed.size());
	if (deflate(&stream, Z_FINISH) != Z_STREAM_END) return 1;
	const auto compressed_size = static_cast<std::size_t>(stream.total_out);
	if (deflateEnd(&stream) != Z_OK) return 1;
	auto elapsed = std::chrono::duration_cast<std::chrono::nanoseconds>(std::chrono::steady_clock::now() - start).count();
	struct rusage usage {};
	getrusage(RUSAGE_SELF, &usage);
	long long rss = static_cast<long long>(usage.ru_maxrss);
#if defined(__APPLE__)
	// macOS reports ru_maxrss in bytes; Linux and the BSDs report KiB.
#else
	rss *= 1024;
#endif
	FILE *out = std::fopen(argv[2], "wb");
	if (out == nullptr) return 1;
	if (std::fwrite(compressed.data(), 1, compressed_size, out) != compressed_size || std::fclose(out) != 0) return 1;
	std::fprintf(stderr, "bench_time_ns %lld\n", static_cast<long long>(elapsed));
	std::fprintf(stderr, "bench_peak_rss_bytes %lld\n", rss);
	std::fprintf(stderr, "bench_zlib_version %s\n", zlibVersion());
	std::printf("%zu\n", compressed_size);
	return 0;
}
