use strict; use warnings;
my $mode=shift @ARGV;
for my $file (@ARGV) {
 open my $in,'<',$file or die $!; local $/; my $source=<$in>; close $in;
 $source =~ s{^(fn (?:dfdeflateDistCodeIndex|distCodeIndex)\(distance:int64\) int64\n)\{.*?^\}}{$1 . "{\n\tif distance <= 4 { ret distance - 1 }\n\tif distance > 32768 { ret 29 }\n\tvalue = distance - 1\n\textra = 62 - int64(rawClz64(uint64(value)))\n\tret 2 + extra * 2 + ((value >> extra) & 1)\n}"}mse == 1 or die "distance helper missing\n";
 if ($mode eq 'both') {
  $source =~ s{^(fn (?:dfdeflateLengthCodeIndex|lengthCodeIndex)\(length:int64\) int64\n)\{.*?^\}}{$1 . "{\n\tif length == 258 { ret 28 }\n\tif length <= 10 { ret length - 3 }\n\tif length > 226 { ret 27 }\n\tvalue = length - 3\n\textra = 61 - int64(rawClz64(uint64(value)))\n\tret 4 + extra * 4 + ((value >> extra) & 3)\n}"}mse == 1 or die "length helper missing\n";
 }
 open my $out,'>',$file or die $!; print $out $source; close $out;
}
