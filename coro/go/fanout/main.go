package main

import (
	"coro/benchutil"
	"fmt"
	"runtime"
	"sync"
	"time"
)

func fanout(tasks int, returned *sync.WaitGroup) {
	defer returned.Done()
	if tasks <= 1 {
		return
	}
	left := (tasks - 1) / 2
	right := tasks - 1 - left
	if left > 0 {
		go fanout(left, returned)
	}
	if right > 0 {
		go fanout(right, returned)
	}
}

func main() {
	n := benchutil.TaskCount(100000)
	benchutil.WarmWorkers(runtime.GOMAXPROCS(0))
	var returned sync.WaitGroup
	returned.Add(n)
	start := time.Now()
	go fanout(n, &returned)
	returned.Wait()
	elapsed := time.Since(start).Nanoseconds()
	fmt.Printf("fanout %d -> %d\n", n, n)
	fmt.Printf("bench_time_ns %d\n", elapsed)
	fmt.Printf("bench_peak_rss_bytes %d\n", benchutil.PeakRSSBytes())
}
