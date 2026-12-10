// Command synthetic generates deterministic modern and edge-case compression
// benchmark inputs (JSON API payload, incompressible high-entropy bytes, and
// alternating mixed-entropy chunks) into a target directory.
package main

import (
	"bufio"
	"encoding/binary"
	"fmt"
	"os"
	"path/filepath"
)

const targetBytes = 4 * 1024 * 1024

type splitMix64 struct {
	state uint64
}

func (s *splitMix64) next() uint64 {
	s.state += 0x9e3779b97f4a7c15
	z := s.state
	z = (z ^ (z >> 30)) * 0xbf58476d1ce4e5b9
	z = (z ^ (z >> 27)) * 0x94d049bb133111eb
	return z ^ (z >> 31)
}

func writeIncompressible(path string) error {
	f, err := os.Create(path)
	if err != nil {
		return err
	}
	defer f.Close()
	w := bufio.NewWriterSize(f, 64*1024)
	rng := splitMix64{state: 0x243f6a8885a308d3}
	var buf [8]byte
	for written := 0; written < targetBytes; written += 8 {
		binary.LittleEndian.PutUint64(buf[:], rng.next())
		if _, err := w.Write(buf[:]); err != nil {
			return err
		}
	}
	return w.Flush()
}

func formatJSONRecord(rng *splitMix64, id int) string {
	statuses := [4]string{"ok", "pending", "cached", "retry"}
	regions := [5]string{"eu-west-1", "us-east-1", "ap-northeast-1", "eu-central-1", "us-west-2"}
	methods := [4]string{"GET", "POST", "PUT", "DELETE"}
	paths := [6]string{"/v1/items", "/v1/orders", "/v1/users/profile", "/v1/metrics/ingest", "/v1/search", "/v1/sessions"}

	r1 := rng.next()
	r2 := rng.next()
	status := statuses[r1&3]
	region := regions[(r1>>2)%5]
	method := methods[(r1>>5)&3]
	endpoint := paths[(r1>>7)%6]
	latency := float64(r2%25000) / 100.0
	bytesOut := 128 + (r2>>16)%65536
	sec := id % 60
	min := (id / 60) % 60
	hr := (id / 3600) % 24
	day := 1 + (id/86400)%28
	return fmt.Sprintf(
		`{"id":%d,"request_id":"%016x-%016x","timestamp":"2026-10-%02dT%02d:%02d:%02dZ","region":"%s","method":"%s","path":"%s","status":"%s","latency_ms":%.2f,"bytes":%d,"tags":["api","v1","%s"]}`,
		id, r1, r2, day, hr, min, sec, region, method, endpoint, status, latency, bytesOut, region,
	)
}

func writeJSON(path string) error {
	f, err := os.Create(path)
	if err != nil {
		return err
	}
	defer f.Close()
	w := bufio.NewWriterSize(f, 64*1024)
	rng := splitMix64{state: 0x13198a2e03707344}
	if _, err := w.WriteString("[\n"); err != nil {
		return err
	}
	written := 2
	for id := 1; written < targetBytes-256; id++ {
		prefix := ""
		if id > 1 {
			prefix = ",\n"
		}
		rec := prefix + formatJSONRecord(&rng, id)
		if _, err := w.WriteString(rec); err != nil {
			return err
		}
		written += len(rec)
	}
	if _, err := w.WriteString("\n]\n"); err != nil {
		return err
	}
	return w.Flush()
}

func writeMixedEntropy(path string) error {
	f, err := os.Create(path)
	if err != nil {
		return err
	}
	defer f.Close()
	w := bufio.NewWriterSize(f, 64*1024)
	rng := splitMix64{state: 0xa4093822299f31d0}
	const chunk = 64 * 1024
	var buf [8]byte
	id := 1
	for offset := 0; offset < targetBytes; offset += chunk {
		if (offset/chunk)%2 == 0 {
			chunkWritten := 0
			for chunkWritten < chunk {
				rec := formatJSONRecord(&rng, id) + "\n"
				id++
				if chunkWritten+len(rec) > chunk {
					rec = rec[:chunk-chunkWritten]
				}
				if _, err := w.WriteString(rec); err != nil {
					return err
				}
				chunkWritten += len(rec)
			}
		} else {
			for j := 0; j < chunk; j += 8 {
				binary.LittleEndian.PutUint64(buf[:], rng.next())
				if _, err := w.Write(buf[:]); err != nil {
					return err
				}
			}
		}
	}
	return w.Flush()
}

func main() {
	if len(os.Args) != 2 {
		fmt.Fprintf(os.Stderr, "usage: %s <output-dir>\n", os.Args[0])
		os.Exit(2)
	}
	outDir := os.Args[1]
	if err := os.MkdirAll(outDir, 0o755); err != nil {
		fmt.Fprintf(os.Stderr, "mkdir: %v\n", err)
		os.Exit(1)
	}
	if err := writeJSON(filepath.Join(outDir, "json-api.json")); err != nil {
		fmt.Fprintf(os.Stderr, "json: %v\n", err)
		os.Exit(1)
	}
	if err := writeIncompressible(filepath.Join(outDir, "incompressible.bin")); err != nil {
		fmt.Fprintf(os.Stderr, "incompressible: %v\n", err)
		os.Exit(1)
	}
	if err := writeMixedEntropy(filepath.Join(outDir, "mixed-entropy.bin")); err != nil {
		fmt.Fprintf(os.Stderr, "mixed: %v\n", err)
		os.Exit(1)
	}
}
