#!/usr/bin/env bash
set -euo pipefail
out=/tmp/meh-clz-code-index-20261018
perl -0777 - "$out" > "$out/index.meh" <<'PERL'
use strict; use warnings;
my $root=$ARGV[0];
for my $variant ('baseline','distance','both') {
 for my $i (0..1) {
  my $file="$root/$variant/" . ($i ? 'gzip' : 'deflate') . '-tokens.meh';
  open my $in,'<',$file or die $!; local $/; my $source=<$in>;
  for my $kind ('Length','Dist') {
   my $name=$i ? lcfirst($kind) . 'CodeIndex' : 'dfdeflate' . $kind . 'CodeIndex';
   my ($fn)=$source =~ /^(fn \Q$name\E\(.*?^\})/ms;
   defined $fn or die "missing $file $name";
   $fn =~ s/^fn \w+\(/fn ${kind}${variant}$i(/;
   print "\@unsafe\n$fn\n";
  }
 }
}
PERL
cat >> "$out/index.meh" <<'MEH'
@unsafe
fn main()
{
 lengths = [3,4,5,6,7,8,9,10,11,13,15,17,19,23,27,31,35,43,51,59,67,83,99,115,131,163,195,227,258]
 distances = [1,2,3,4,5,7,9,13,17,25,33,49,65,97,129,193,257,385,513,769,1025,1537,2049,3073,4097,6145,8193,12289,16385,24577]
 expected = 0
 for value = 3; value <= 258; value += 1
 {
  if expected + 1 < len(lengths) and value >= lengths[expected + 1] { expected += 1 }
  if Lengthbaseline0(value) != expected or Lengthbaseline1(value) != expected or Lengthdistance0(value) != expected or Lengthdistance1(value) != expected or Lengthboth0(value) != expected or Lengthboth1(value) != expected { eprintln("length {} expected {}", value, expected); exit(1) }
 }
 expected = 0
 for value = 1; value <= 32768; value += 1
 {
  if expected + 1 < len(distances) and value >= distances[expected + 1] { expected += 1 }
  if Distbaseline0(value) != expected or Distbaseline1(value) != expected or Distdistance0(value) != expected or Distdistance1(value) != expected or Distboth0(value) != expected or Distboth1(value) != expected { eprintln("distance {} expected {}", value, expected); exit(2) }
 }
 println("code indices: all 33024 valid inputs match format bases across six implementations")
}
MEH
for backend in native llvm; do
 selected=''; if [[ $backend == llvm ]]; then selected=llvm; fi
 if ! MEH_BACKEND=$selected MEH_CACHE_DIR="$out/cache-index" "$out/compiler" build "$out/index.meh" --stdlib "$out/stdlib" --runtime full --static-runtime --static-stdlib -O2 --force -o "$out/index-$backend" > "$out/index-$backend.build.log" 2>&1; then cat "$out/index-$backend.build.log"; exit 1; fi
 gtimeout -k 5 60 "$out/index-$backend"
done
