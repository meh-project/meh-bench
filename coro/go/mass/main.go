// mass: hold N goroutines blocked, then release and join them
package main

import (
	"coro/benchutil"
	"fmt"
	"time"
)

func main() {
	n := benchutil.TaskCount(100000)
	start := make(chan int)
	done := make(chan int, n)
	t0 := time.Now()
	for i := 0; i < n; i++ {
		go func() {
			<-start
			done <- 1
		}()
	}
	for i := 0; i < n; i++ {
		start <- 1
	}
	total := 0
	for i := 0; i < n; i++ {
		total += <-done
	}
	elapsed := time.Since(t0).Nanoseconds()
	fmt.Printf("mass %d -> %d\n", n, total)
	fmt.Printf("bench_time_ns %d\n", elapsed)
	fmt.Printf("bench_peak_rss_bytes %d\n", benchutil.PeakRSSBytes())
}
