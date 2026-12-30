// inflate-memory preloads a .gz file, times only zlib inflation, then writes
// the decoded bytes after timing for byte-for-byte verification.
#include <zlib.h>

#include <chrono>
#include <cstdint>
#include <cstdio>
#include <sys/resource.h>
#include <vector>

int main(int argc, char **argv) {
	if (argc != 3) return 2;
	FILE *input = std::fopen(argv[1], "rb");
	if (input == nullptr) return 1;
	if (std::fseek(input, 0, SEEK_END) != 0) return 1;
	long size = std::ftell(input);
	if (size < 0 || std::fseek(input, 0, SEEK_SET) != 0) return 1;
	std::vector<unsigned char> compressed(static_cast<size_t>(size));
	if (std::fread(compressed.data(), 1, compressed.size(), input) != compressed.size()) return 1;
	if (std::fclose(input) != 0) return 1;

	auto start = std::chrono::steady_clock::now();
	z_stream stream{};
	stream.next_in = compressed.data();
	stream.avail_in = static_cast<uInt>(compressed.size());
	if (inflateInit2(&stream, 16 + MAX_WBITS) != Z_OK) return 1;
	std::vector<unsigned char> output;
	if (compressed.size() >= 18) {
		const size_t n = compressed.size();
		const uint32_t isize =
			static_cast<uint32_t>(compressed[n - 4]) |
			(static_cast<uint32_t>(compressed[n - 3]) << 8) |
			(static_cast<uint32_t>(compressed[n - 2]) << 16) |
			(static_cast<uint32_t>(compressed[n - 1]) << 24);
		if (isize > 0 && isize <= (256u << 20)) output.reserve(isize);
	}
	unsigned char buffer[65536];
	int status;
	do {
		stream.next_out = buffer;
		stream.avail_out = sizeof buffer;
		status = inflate(&stream, Z_NO_FLUSH);
		if (status != Z_OK && status != Z_STREAM_END) {
			inflateEnd(&stream);
			return 1;
		}
		output.insert(output.end(), buffer, buffer + (sizeof buffer - stream.avail_out));
	} while (status != Z_STREAM_END);
	if (inflateEnd(&stream) != Z_OK) return 1;
	auto elapsed = std::chrono::duration_cast<std::chrono::nanoseconds>(std::chrono::steady_clock::now() - start).count();

	FILE *destination = std::fopen(argv[2], "wb");
	if (destination == nullptr) return 1;
	if (std::fwrite(output.data(), 1, output.size(), destination) != output.size() || std::fclose(destination) != 0) return 1;
	struct rusage usage {};
	getrusage(RUSAGE_SELF, &usage);
	long long rss = static_cast<long long>(usage.ru_maxrss);
#if !defined(__APPLE__)
	rss *= 1024;
#endif
	std::fprintf(stderr, "bench_time_ns %lld\n", static_cast<long long>(elapsed));
	std::fprintf(stderr, "bench_peak_rss_bytes %lld\n", rss);
	std::printf("%zu\n", output.size());
	return 0;
}
