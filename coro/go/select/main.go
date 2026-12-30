// select: N selects between two channels
package main

import (
	"coro/benchutil"
	"fmt"
	"time"
)

func main() {
	const n = 500000
	a := make(chan int, 1)
	b := make(chan int, 1)
	done := make(chan int)
	start := time.Now()
	go func() {
		total := 0
		for i := 0; i < n; i++ {
			select {
			case x := <-a:
				total += x
			case x := <-b:
				total += x
			}
		}
		done <- total
	}()
	for i := 0; i < n; i++ {
		if i%2 == 0 {
			a <- 1
		} else {
			b <- 1
		}
	}
	total := <-done
	elapsed := time.Since(start).Nanoseconds()
	fmt.Printf("select %d -> %d\n", n, total)
	fmt.Printf("bench_time_ns %d\n", elapsed)
	fmt.Printf("bench_peak_rss_bytes %d\n", benchutil.PeakRSSBytes())
}
