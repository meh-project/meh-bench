// Compare prebuilt gzip workloads on the pinned corpus, without timed builds.
package main

import (
	"bytes"
	"compress/gzip"
	"crypto/sha256"
	"encoding/hex"
	"flag"
	"fmt"
	"io"
	"os"
	"os/exec"
	"path/filepath"
	"runtime"
	"sort"
	"strconv"
	"strings"
)

type sample struct{ ns, rss int64 }

func workload(bin, input, output string) (sample, []byte, error) {
	args := []string{input}
	if !strings.HasPrefix(filepath.Base(bin), "gunzip_stream_") {
		args = append(args, output)
	}
	cmd := exec.Command(bin, args...)
	var stderr bytes.Buffer
	cmd.Stderr = &stderr
	stdout, err := cmd.Output()
	if err != nil {
		return sample{}, nil, fmt.Errorf("%s: %w\n%s\n%s", bin, err, stdout, stderr.String())
	}
	var s sample
	for _, line := range strings.Split(stderr.String(), "\n") {
		var key string
		var value int64
		fmt.Sscanf(line, "%s %d", &key, &value)
		switch key {
		case "bench_time_ns":
			s.ns = value
		case "bench_peak_rss_bytes":
			s.rss = value
		}
	}
	if s.ns <= 0 {
		return s, nil, fmt.Errorf("%s: missing operation timing", bin)
	}
	return s, stdout, nil
}

func checkDecode(path string, plain []byte) error {
	f, err := os.Open(path)
	if err != nil {
		return err
	}
	defer f.Close()
	r, err := gzip.NewReader(f)
	if err != nil {
		return err
	}
	defer r.Close()
	back, err := io.ReadAll(r)
	if err != nil {
		return fmt.Errorf("%s: %w", path, err)
	}
	if !bytes.Equal(back, plain) {
		return fmt.Errorf("%s: decoded bytes differ", path)
	}
	return nil
}

func benchmark(inputs, bins, dest, manifest string, variants []string, repeats int) error {
	if repeats < 1 || len(variants) < 1 {
		return fmt.Errorf("positive repeats and at least one variant required")
	}
	if err := os.MkdirAll(dest, 0755); err != nil {
		return err
	}
	meta, err := os.Create(filepath.Join(dest, "provenance.txt"))
	if err != nil {
		return err
	}
	defer meta.Close()
	fmt.Fprintf(meta, "repeats=%d\ninputs=%s\nbins=%s\n", repeats, inputs, bins)
	fmt.Fprintf(meta, "reference=%s %s/%s gzip.BestCompression\n", runtime.Version(), runtime.GOOS, runtime.GOARCH)
	for _, v := range variants {
		if v == "" || strings.ContainsAny(v, "/\\") {
			return fmt.Errorf("invalid variant %q", v)
		}
		for _, op := range []string{"compress", "decompress", "gunzip_stream"} {
			path := filepath.Join(bins, op+"_"+v)
			b, err := os.ReadFile(path)
			if err != nil {
				return err
			}
			fmt.Fprintf(meta, "%x  %s\n", sha256.Sum256(b), path)
		}
	}
	m, err := os.ReadFile(manifest)
	if err != nil {
		return err
	}
	raw, err := os.Create(filepath.Join(dest, "samples.tsv"))
	if err != nil {
		return err
	}
	defer raw.Close()
	summary, err := os.Create(filepath.Join(dest, "summary.tsv"))
	if err != nil {
		return err
	}
	defer summary.Close()
	sizes, err := os.Create(filepath.Join(dest, "sizes.tsv"))
	if err != nil {
		return err
	}
	defer sizes.Close()
	fmt.Fprintln(raw, "file\toperation\tvariant\tround\tns\tpeak_rss_bytes")
	fmt.Fprintln(summary, "file\toperation\tvariant\tmedian_ns\tp95_ns\tmedian_peak_rss_bytes\tmedian_peak_rss_kib\tdelta_peak_rss_kib_vs_first")
	fmt.Fprintln(sizes, "file\tvariant\tinput_bytes\tgzip_bytes")
	files := 0
	for _, line := range strings.Split(string(m), "\n") {
		fields := strings.Fields(line)
		if len(fields) == 0 {
			continue
		}
		if len(fields) != 2 {
			return fmt.Errorf("invalid manifest line %q", line)
		}
		name := fields[1]
		if filepath.IsAbs(name) || strings.HasPrefix(filepath.Clean(name), "..") {
			return fmt.Errorf("invalid input path %q", name)
		}
		input := filepath.Join(inputs, name)
		plain, err := os.ReadFile(input)
		if err != nil {
			return err
		}
		sum := sha256.Sum256(plain)
		if hex.EncodeToString(sum[:]) != fields[0] {
			return fmt.Errorf("input hash mismatch: %s", name)
		}
		fmt.Fprintf(meta, "%x  %s\n", sum, name)
		// Reference gzip has no filename/mtime and is generated before measurements.
		var ref bytes.Buffer
		w, err := gzip.NewWriterLevel(&ref, gzip.BestCompression)
		if err != nil {
			return err
		}
		if _, err := w.Write(plain); err != nil {
			return err
		}
		if err := w.Close(); err != nil {
			return err
		}
		prefix := filepath.Join(dest, strings.ReplaceAll(name, "/", "_"))
		reference := prefix + ".reference.gz"
		if err := os.WriteFile(reference, ref.Bytes(), 0644); err != nil {
			return err
		}
		encoded := []string{reference}
		for _, v := range variants {
			path := prefix + "." + v + ".gz"
			if _, _, err := workload(filepath.Join(bins, "compress_"+v), input, path); err != nil {
				return err
			}
			if err := checkDecode(path, plain); err != nil {
				return err
			}
			st, err := os.Stat(path)
			if err != nil {
				return err
			}
			fmt.Fprintf(sizes, "%s\t%s\t%d\t%d\n", name, v, len(plain), st.Size())
			encoded = append(encoded, path)
		}
		// Cross-check both decoder forms against every encoder before timing.
		for _, v := range variants {
			for _, path := range encoded {
				out := prefix + ".decoded"
				if _, _, err := workload(filepath.Join(bins, "decompress_"+v), path, out); err != nil {
					return err
				}
				back, err := os.ReadFile(out)
				if err != nil {
					return err
				}
				if !bytes.Equal(back, plain) {
					return fmt.Errorf("%s: %s decoded bytes differ", name, v)
				}
				_, count, err := workload(filepath.Join(bins, "gunzip_stream_"+v), path, "")
				if err != nil {
					return err
				}
				if strings.TrimSpace(string(count)) != strconv.Itoa(len(plain)) {
					return fmt.Errorf("%s: %s streaming count differs", name, v)
				}
			}
		}
		for _, op := range []string{"compress", "decompress", "gunzip_stream"} {
			samples := make([][]sample, len(variants))
			in := reference
			if op == "compress" {
				in = input
			}
			for round := 0; round < repeats; round++ {
				for j := range variants {
					i := (round + j) % len(variants)
					s, _, err := workload(filepath.Join(bins, op+"_"+variants[i]), in, prefix+".timed")
					if err != nil {
						return err
					}
					samples[i] = append(samples[i], s)
					fmt.Fprintf(raw, "%s\t%s\t%s\t%d\t%d\t%d\n", name, op, variants[i], round+1, s.ns, s.rss)
				}
			}
			var firstRSS int64
			for i, v := range variants {
				times, rss := []int64{}, []int64{}
				for _, s := range samples[i] {
					times = append(times, s.ns)
					rss = append(rss, s.rss)
				}
				sort.Slice(times, func(i, j int) bool { return times[i] < times[j] })
				sort.Slice(rss, func(i, j int) bool { return rss[i] < rss[j] })
				medianRSS := rss[len(rss)/2]
				if i == 0 {
					firstRSS = medianRSS
				}
				fmt.Fprintf(summary, "%s\t%s\t%s\t%d\t%d\t%d\t%.2f\t%+.2f\n", name, op, v, times[len(times)/2], times[(95*len(times)+99)/100-1], medianRSS, float64(medianRSS)/1024, float64(medianRSS-firstRSS)/1024)
			}
		}
		fmt.Println("verified and measured", name)
		files++
	}
	if files == 0 {
		return fmt.Errorf("empty input manifest")
	}
	for _, f := range []*os.File{raw, summary, sizes, meta} {
		if err := f.Sync(); err != nil {
			return err
		}
	}
	return nil
}

func main() {
	inputs := flag.String("inputs", "/tmp/meh-compression-corpora/inputs", "verified input directory")
	bins := flag.String("bins", "", "directory containing <operation>_<variant> executables")
	output := flag.String("output", "", "results directory (must not already exist)")
	manifest := flag.String("manifest", "bench/gzip/corpus/inputs.sha256", "input hashes")
	variants := flag.String("variants", "meh,cpp,go", "comma-separated executable suffixes")
	repeats := flag.Int("repeats", 7, "interleaved samples per variant")
	flag.Parse()
	if *bins == "" || *output == "" {
		flag.Usage()
		os.Exit(1)
	}
	if _, err := os.Stat(*output); !os.IsNotExist(err) {
		fmt.Fprintln(os.Stderr, "output directory must be new")
		os.Exit(1)
	}
	if err := benchmark(*inputs, *bins, *output, *manifest, strings.Split(*variants, ","), *repeats); err != nil {
		fmt.Fprintln(os.Stderr, err)
		os.Exit(1)
	}
}
