use strict; use warnings;
for my $file (@ARGV) {
 open my $in,'<',$file or die $!; local $/; my $source=<$in>; close $in;
 $source =~ s/(\t\t\tl = l \+ 64\n\t\t\}\n\t\}\n)/$1\t\/\/ Input is immutable, so word comparisons also allow overlapping ranges.\n\tfor l + 8 <= limit\n\t{\n\t\tdiff = rawLoad64(items, pos + l) ^ rawLoad64(items, off + l)\n\t\tif diff != 0 { ret l + rawCtz64(diff) \/ 8 }\n\t\tl = l + 8\n\t}\n/ == 1 or die "tail missing";
 open my $out,'>',$file or die $!; print $out $source; close $out;
}
