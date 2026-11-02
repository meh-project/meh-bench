package main

import (
	"strings"
	"testing"
)

func TestUnicodeOrderAndBoundaries(t *testing.T) {
	var doc node
	// Supplied compound spelling must not duplicate its constituent signs.
	word := node{Node: "l"}
	word.F.Lang = "akk-x-neoass"
	word.F.GDL = []grapheme{{Group: []grapheme{{UTF8: "𒀀"}, {Seq: []grapheme{{UTF8: "𒈾"}}}}}}
	compound := word
	compound.F.GDL = []grapheme{{UTF8: "𒈗", Group: []grapheme{{UTF8: "duplicate"}}}}
	gap := word
	gap.F.GDL = []grapheme{{X: "ellipsis"}}
	doc.CDL = []node{{Type: "line-start"}, word, compound, {CDL: []node{{Type: "line-start"}, gap}}}
	var lines []string
	var line strings.Builder
	if err := textLines(doc.CDL, &lines, &line); err != nil {
		t.Fatal(err)
	}
	if strings.Join(lines, "\n")+"\n"+line.String() != "𒀀𒈾 𒈗\n…" {
		t.Fatalf("unexpected lines %q / %q", lines, line.String())
	}
}

func TestRejectMissingUnicodeAndUnexpectedLanguage(t *testing.T) {
	for _, lang := range []string{"akk-x-neoass", "sux"} {
		word := node{Node: "l"}
		word.F.Lang = lang
		var lines []string
		var line strings.Builder
		if err := textLines([]node{word}, &lines, &line); err == nil {
			t.Fatalf("accepted missing Unicode/language %q", lang)
		}
	}
	var out strings.Builder
	if err := signs(&out, []grapheme{{}}); err == nil {
		t.Fatal("accepted unknown grapheme")
	}
}
