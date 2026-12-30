package main

import (
	"coro/benchutil"
	"fmt"
	"runtime"
	"sync"
	"time"
)

func main() {
	n := benchutil.TaskCount(100000)
	runtime.GOMAXPROCS(1)
	benchutil.WarmWorkers(1)
	startGate := make(chan struct{})
	arrived := make(chan struct{}, n)
	var returned sync.WaitGroup
	returned.Add(n)
	start := time.Now()
	for i := 0; i < n; i++ {
		go func() {
			defer returned.Done()
			arrived <- struct{}{}
			<-startGate
		}()
	}
	for i := 0; i < n; i++ {
		<-arrived
	}
	close(startGate)
	returned.Wait()
	elapsed := time.Since(start).Nanoseconds()
	fmt.Printf("spawnlocal %d -> %d\n", n, n)
	fmt.Printf("bench_time_ns %d\n", elapsed)
	fmt.Printf("bench_peak_rss_bytes %d\n", benchutil.PeakRSSBytes())
}
