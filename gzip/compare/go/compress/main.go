// Compresses a file with compress/gzip, writing the .gz to the second
// argument and printing the compressed size. Usage: compress <in> <out.gz>
package main

import (
	"bytes"
	"compress/gzip"
	"fmt"
	"os"
	"runtime"
	"syscall"
	"time"
)

func main() {
	if len(os.Args) != 3 {
		os.Exit(2)
	}
	data, err := os.ReadFile(os.Args[1])
	if err != nil {
		panic(err)
	}
	start := time.Now()
	var compressed bytes.Buffer
	w := gzip.NewWriter(&compressed)
	if _, err := w.Write(data); err != nil {
		panic(err)
	}
	if err := w.Close(); err != nil {
		panic(err)
	}
	elapsed := time.Since(start)
	var usage syscall.Rusage
	if err := syscall.Getrusage(syscall.RUSAGE_SELF, &usage); err != nil {
		panic(err)
	}
	rss := usage.Maxrss
	if runtime.GOOS != "darwin" {
		rss *= 1024
	}
	if err := os.WriteFile(os.Args[2], compressed.Bytes(), 0o644); err != nil {
		panic(err)
	}
	fmt.Fprintf(os.Stderr, "bench_time_ns %d\n", elapsed.Nanoseconds())
	fmt.Fprintf(os.Stderr, "bench_peak_rss_bytes %d\n", rss)
	fmt.Println(compressed.Len())
}
