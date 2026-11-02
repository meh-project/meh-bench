package main

import (
	"compress/gzip"
	"fmt"
	"io"
	"os"
	"runtime"
	"syscall"
	"time"
)

func main() {
	if len(os.Args) != 2 {
		os.Exit(2)
	}
	in, err := os.Open(os.Args[1])
	if err != nil {
		panic(err)
	}
	start := time.Now()
	r, err := gzip.NewReader(in)
	if err != nil {
		panic(err)
	}
	n, err := io.Copy(io.Discard, r)
	elapsed := time.Since(start)
	if closeErr := r.Close(); err == nil {
		err = closeErr
	}
	if closeErr := in.Close(); err == nil {
		err = closeErr
	}
	if err != nil {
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
	fmt.Println(n)
}
