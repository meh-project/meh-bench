package benchutil

import (
	"runtime"
	"syscall"
)

// PeakRSSBytes returns this process's peak resident set size in bytes.
func PeakRSSBytes() int64 {
	var usage syscall.Rusage
	if err := syscall.Getrusage(syscall.RUSAGE_SELF, &usage); err != nil {
		return 0
	}
	if runtime.GOOS == "darwin" {
		return usage.Maxrss
	}
	return usage.Maxrss * 1024
}
