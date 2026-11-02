// Decompresses a .gz file with compress/gzip, writing the result to the
// second argument and printing its size. Usage: decompress <in.gz> <out>
package main

import (
	"bytes"
	"compress/gzip"
	"fmt"
	"io"
	"os"
	"runtime"
	"syscall"
	"time"
)

func main() {
	if len(os.Args) != 3 {
		os.Exit(2)
	}
	raw, err := os.ReadFile(os.Args[1])
	if err != nil {
		panic(err)
	}
	start := time.Now()
	r, err := gzip.NewReader(bytes.NewReader(raw))
	if err != nil {
		panic(err)
	}
	out, err := io.ReadAll(r)
	if err != nil {
		panic(err)
	}
	if err := r.Close(); err != nil {
		panic(err)
	}
	elapsed := time.Since(start)
	if err := os.WriteFile(os.Args[2], out, 0o644); err != nil {
		panic(err)
	}
	var usage syscall.Rusage
	if err := syscall.Getrusage(syscall.RUSAGE_SELF, &usage); err != nil {
		panic(err)
	}
	rss := usage.Maxrss
	if runtime.GOOS != "darwin" {
		rss *= 1024
	}
	fmt.Fprintf(os.Stderr, "bench_time_ns %d\n", elapsed.Nanoseconds())
	fmt.Fprintf(os.Stderr, "bench_peak_rss_bytes %d\n", rss)
	fmt.Println(len(out))
}
