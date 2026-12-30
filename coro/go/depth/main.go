// depth: N nested frames built by a post-order recursion that sends through a
// channel; grows the goroutine stack on demand.
package main

import (
	"coro/benchutil"
	"fmt"
	"time"
)

func fill(n int, sink chan int) {
	if n > 0 {
		fill(n-1, sink)
		sink <- n
	}
}

func main() {
	const n = 4000
	sink := make(chan int, n)
	done := make(chan int)
	start := time.Now()
	go func() {
		fill(n, sink)
		done <- 1
	}()
	<-done
	total := 0
	for i := 0; i < n; i++ {
		total += <-sink
	}
	elapsed := time.Since(start).Nanoseconds()
	fmt.Printf("depth %d -> %d\n", n, total)
	fmt.Printf("bench_time_ns %d\n", elapsed)
	fmt.Printf("bench_peak_rss_bytes %d\n", benchutil.PeakRSSBytes())
}
