package main

import (
	"coro/benchutil"
	"fmt"
	"time"
)

func main() {
	const n = 200000
	c := make(chan int, n)
	start := time.Now()
	for i := 0; i < n; i++ {
		go func() { c <- 1 }()
	}
	total := 0
	for i := 0; i < n; i++ {
		total += <-c
	}
	elapsed := time.Since(start).Nanoseconds()
	fmt.Printf("spawnburst %d -> %d\n", n, total)
	fmt.Printf("bench_time_ns %d\n", elapsed)
	fmt.Printf("bench_peak_rss_bytes %d\n", benchutil.PeakRSSBytes())
}
