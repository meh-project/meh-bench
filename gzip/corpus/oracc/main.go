// Extract the supplied Unicode spellings from ORACC's SAA01 CDL records.
package main

import (
	"archive/zip"
	"bytes"
	"encoding/json"
	"fmt"
	"io"
	"os"
	"sort"
	"strings"
	"unicode/utf8"
)

type grapheme struct {
	UTF8  string     `json:"utf8"`
	X     string     `json:"x"`
	Group []grapheme `json:"group"`
	Seq   []grapheme `json:"seq"`
}

type node struct {
	Node string `json:"node"`
	Type string `json:"type"`
	CDL  []node `json:"cdl"`
	F    struct {
		Lang string     `json:"lang"`
		GDL  []grapheme `json:"gdl"`
	} `json:"f"`
}

func signs(out *strings.Builder, items []grapheme) error {
	for _, item := range items {
		// A compound's supplied spelling takes precedence over its parts.
		if item.UTF8 != "" {
			out.WriteString(item.UTF8)
		} else if item.X == "ellipsis" {
			out.WriteRune('…')
		} else {
			if len(item.Group)+len(item.Seq) == 0 {
				return fmt.Errorf("grapheme without a Unicode spelling")
			}
			if err := signs(out, item.Group); err != nil {
				return err
			}
			if err := signs(out, item.Seq); err != nil {
				return err
			}
		}
	}
	return nil
}

func textLines(items []node, lines *[]string, line *strings.Builder) error {
	for _, item := range items {
		if item.Type == "line-start" && line.Len() != 0 {
			*lines = append(*lines, line.String())
			line.Reset()
		}
		if item.Node == "l" {
			if !strings.HasPrefix(item.F.Lang, "akk") {
				return fmt.Errorf("unexpected language %q", item.F.Lang)
			}
			var word strings.Builder
			if err := signs(&word, item.F.GDL); err != nil {
				return err
			}
			if word.Len() == 0 {
				return fmt.Errorf("word without a Unicode spelling")
			}
			if line.Len() != 0 {
				line.WriteByte(' ')
			}
			line.WriteString(word.String())
		}
		if err := textLines(item.CDL, lines, line); err != nil {
			return err
		}
	}
	return nil
}

func extract(archive, output string) error {
	z, err := zip.OpenReader(archive)
	if err != nil {
		return err
	}
	defer z.Close()
	sort.Slice(z.File, func(i, j int) bool { return z.File[i].Name < z.File[j].Name })
	var result bytes.Buffer
	texts := 0
	for _, file := range z.File {
		if !strings.HasPrefix(file.Name, "saao/saa01/corpusjson/") || !strings.HasSuffix(file.Name, ".json") {
			continue
		}
		r, err := file.Open()
		if err != nil {
			return err
		}
		var doc node
		err = json.NewDecoder(io.LimitReader(r, 32<<20)).Decode(&doc)
		r.Close()
		if err != nil {
			return fmt.Errorf("%s: %w", file.Name, err)
		}
		var line strings.Builder
		var lines []string
		if err := textLines(doc.CDL, &lines, &line); err != nil {
			return fmt.Errorf("%s: %w", file.Name, err)
		}
		if line.Len() != 0 {
			lines = append(lines, line.String())
		}
		if len(lines) != 0 {
			result.WriteString(strings.Join(lines, "\n"))
			result.WriteString("\n\n")
			texts++
		}
	}
	if texts == 0 || !utf8.Valid(result.Bytes()) {
		return fmt.Errorf("archive contains no valid UTF-8 texts")
	}
	if err := os.WriteFile(output, result.Bytes(), 0644); err != nil {
		return err
	}
	fmt.Fprintf(os.Stderr, "ORACC: %d texts, %d bytes\n", texts, result.Len())
	return nil
}

func main() {
	if len(os.Args) != 3 {
		fmt.Fprintln(os.Stderr, "usage: oracc <saao-saa01.zip> <output.txt>")
		os.Exit(1)
	}
	if err := extract(os.Args[1], os.Args[2]); err != nil {
		fmt.Fprintln(os.Stderr, err)
		os.Exit(1)
	}
}
