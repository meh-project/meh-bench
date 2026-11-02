package benchutil

import (
	"runtime"
	"sync"
)

// WarmWorkers forces each configured execution worker onto an OS thread
// outside the timed region, then releases and joins every probe.
func WarmWorkers(procs int) {
	ready := make(chan struct{}, procs)
	release := make(chan struct{})
	var joined sync.WaitGroup
	joined.Add(procs)
	for i := 0; i < procs; i++ {
		go func() {
			runtime.LockOSThread()
			ready <- struct{}{}
			<-release
			runtime.UnlockOSThread()
			joined.Done()
		}()
	}
	for i := 0; i < procs; i++ {
		<-ready
	}
	close(release)
	joined.Wait()
}
