#!/usr/bin/env bash
set -euo pipefail
out=/tmp/meh-match-word-tail-20261018
cp /Users/orb/src/meh/tests/gzip/guard.c "$out/guard.c"
perl -0777 - "$out/stdlib/deflate/match.meh" "$out/stdlib/gzip/match.meh" > "$out/main.meh" <<'PERL'
use strict; use warnings;
for my $i (0 .. 1) {
 open my $in,'<',$ARGV[$i] or die $!; local $/; my $source=<$in>;
 my ($function)=$source =~ /^(fn (?:dfdeflateMatchLenRaw|matchLenRaw)\(.*?^\})/ms;
 defined $function or die "matcher missing\n";
 $function =~ s/^fn \w+\(/fn sampler$i(/;
 print "\@unsafe\n$function\n";
}
PERL
cat "$out/check.meh" >> "$out/main.meh"
for backend in native llvm; do
 selected=''; if [[ $backend == llvm ]]; then selected=llvm; fi
 if ! MEH_BACKEND=$selected MEH_CACHE_DIR="$out/cache" /tmp/meh-correctness-global-isolation/sdk/bin/mehc build "$out/main.meh" --stdlib "$out/stdlib" --runtime full --static-runtime --static-stdlib -O2 --force -o "$out/check-$backend" > "$out/check-$backend.build.log" 2>&1; then cat "$out/check-$backend.build.log"; exit 1; fi
 gtimeout -k 5 60 "$out/check-$backend"
done
