// pingpong: N rendezvous handoffs between two goroutines
package main

import (
	"coro/benchutil"
	"fmt"
	"time"
)

func main() {
	const n = 1000000
	ping := make(chan int, 1)
	pong := make(chan int, 1)
	done := make(chan int)
	start := time.Now()
	go func() {
		for {
			x := <-ping
			if x < 0 {
				done <- 0
				return
			}
			pong <- x + 1
		}
	}()
	for i := 0; i < n; i++ {
		ping <- i
		<-pong
	}
	ping <- -1
	<-done
	elapsed := time.Since(start).Nanoseconds()
	fmt.Printf("pingpong %d ok\n", n)
	fmt.Printf("bench_time_ns %d\n", elapsed)
	fmt.Printf("bench_peak_rss_bytes %d\n", benchutil.PeakRSSBytes())
}
