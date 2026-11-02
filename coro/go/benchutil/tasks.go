package benchutil

import (
	"fmt"
	"os"
	"strconv"
)

// TaskCount returns BENCH_TASKS when it is a positive integer, otherwise the
// workload's stable default count.
func TaskCount(defaultCount int) int {
	raw, present := os.LookupEnv("BENCH_TASKS")
	if !present || raw == "" {
		return defaultCount
	}
	count, err := strconv.Atoi(raw)
	if err != nil || count < 1 {
		fmt.Fprintf(os.Stderr, "BENCH_TASKS must be a positive integer, got %q\n", raw)
		os.Exit(2)
	}
	return count
}
