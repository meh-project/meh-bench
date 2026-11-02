use strict;
use warnings;

# Inspect fixed unit-stride fixture loops after stack-value forwarding. Addresses
# identify headers/exits; the disassembler need not retain temporary labels.
sub read_code {
	my ($file) = @_;
	open my $input, '<', $file or die "$file: $!\n";
	my @code;
	while (<$input>) {
		next unless /^\s*([0-9a-f]+):\s+(?:[0-9a-f]{8}\s+)?(\S+)\s*(.*?)\s*$/;
		my ($address, $op, $args) = (hex($1), $2, $3);
		next if $op =~ /^ARM64_RELOC_/;
		$args =~ s/\s*;.*//;
		push @code, [$address, $op, $args];
	}
	return \@code;
}
sub home {
	my ($args) = @_;
	return undef unless $args =~ /\[sp(?:,\s*#(0x[0-9a-f]+|\d+))?\]/;
	my $value = $1;
	return !defined($value) ? 0 : $value =~ /^0x/ ? hex($value) : 0 + $value;
}
sub target {
	my ($args) = @_;
	return $args =~ /(?:^|,\s*)(0x[0-9a-f]+)(?:\s|$)/ ? hex($1) : undef;
}
sub verify {
	my ($code, $registers, $stack_target) = @_;
	my %index = map { $code->[$_][0] => $_ } 0 .. $#$code;
	my $loops = 0;
	for my $back (0 .. $#$code) {
		my ($address, $op, $args) = @{$code->[$back]};
		my $header = target($args);
		next unless $op eq 'b' && defined($header) && $header < $address;
		die "missing loop header\n" unless exists $index{$header};
		my $first = $index{$header};
		my $exit;
		for my $i ($first .. $back) {
			my ($at, $branch, $operands) = @{$code->[$i]};
			next unless $branch =~ /^(?:b\.|cbn?z$|tbn?z$)/;
			my $destination = target($operands);
			if (defined($destination) && $destination > $address) { $exit = $destination; last; }
		}
		die "missing shared loop exit\n" unless defined($exit) && exists $index{$exit};
		my (%known, %initialised);
		for my $i (0 .. $first - 1) {
			my ($at, $instruction, $operands) = @{$code->[$i]};
			my $slot = home($operands);
			if ($instruction =~ /^(?:str|ldr)$/ && defined($slot) && $operands =~ /^(x\d+),/) {
				my $reg = $1;
				if ($instruction eq 'str') {
					delete $known{$_} for grep { $known{$_} == $slot } keys %known;
				}
				$known{$reg} = $slot;
				$initialised{$reg}++ if $instruction eq 'ldr';
			} elsif ($instruction eq 'mov' && $operands =~ /^(x\d+),\s*(x\d+)$/) {
				my ($to, $from) = ($1, $2);
				if (exists $known{$from}) { $known{$to} = $known{$from}; $initialised{$to}++; } else { delete $known{$to}; }
			} elsif ($instruction =~ /^(?:b(?:\.|$|l|r)|cbn?z$|tbn?z$)/ || $operands =~ /^sp,/) {
				%known = (); %initialised = ();
			} elsif ($instruction !~ /^(?:cmp|cmn|tst|stp|str)$/ && $operands =~ /^([xw]\d+),/) {
				my $reg = $1;
				$reg =~ s/^w/x/;
				delete $known{$reg};
			}
		}
		my %homes;
		for my $reg (@$registers) {
			die "no proven initial home for $reg\n" unless exists $known{$reg};
			# Later loops can retain state written at the preceding shared exit.
			die "unexpected initial home transfer count for $reg\n" unless ($initialised{$reg} || 0) <= 1 && ($loops || ($initialised{$reg} || 0) == 1);
			die "aliased cached homes\n" if exists $homes{$known{$reg}};
			$homes{$known{$reg}} = $reg;
		}
		my ($updates, $extra_stores) = (0, 0);
		for my $i ($first .. $back) {
			my ($at, $instruction, $operands) = @{$code->[$i]};
			my $slot = home($operands);
			die "recurrent cached-home access\n" if defined($slot) && exists $homes{$slot};
			$extra_stores++ if $instruction eq 'str' && defined($slot);
			$updates++ if $instruction eq 'add' && $operands =~ /^x11,\s*x11,\s*#(?:0x)?1$/;
		}
		die "expected one induction update\n" unless $updates == 1;
		die "missing stack-backed excess target\n" if $stack_target && !$extra_stores;
		my %stored;
		for my $i ($index{$exit} .. $index{$exit} + @$registers - 1) {
			die "truncated shared exit\n" if $i > $#$code;
			my ($at, $instruction, $operands) = @{$code->[$i]};
			my $slot = home($operands);
			die "wrong shared-exit home\n" unless $instruction eq 'str' && defined($slot) &&
				$operands =~ /^(x\d+),/ && exists($known{$1}) && $known{$1} == $slot && exists($homes{$slot});
			$stored{$1}++;
		}
		for my $reg (@$registers) { die "missing or repeated exit write for $reg\n" unless ($stored{$reg} || 0) == 1; }
		$loops++;
	}
	die "no loop back edge\n" unless $loops;
}

if (@ARGV == 2 && $ARGV[0] eq '--self-test') {
	my $code = read_code($ARGV[1]);
	my @registers = ('x11');
	verify($code, \@registers, 0);
	my ($store) = grep { $_->[1] eq 'str' && $_->[2] =~ /^x11,/ } @$code;
	die "control fixture has no exit store\n" unless $store;
	my $slot = home($store->[2]);
	my @cases = (
		['missing initial home', sub { my ($op, $args) = @_; return ('mov', 'x11, x17') if $op =~ /^(?:mov|ldr)$/ && $args =~ /^x11,/; return; }],
		['wrong update', sub { my ($op, $args) = @_; return ('add', 'x11, x11, #2') if $op eq 'add' && $args =~ /^x11,\s*x11,/; return; }],
		['wrong exit home', sub { my ($op, $args) = @_; return ('str', 'x11, [sp, #4096]') if $op eq 'str' && $args =~ /^x11,/; return; }],
		['recurrent home access', sub { my ($op, $args) = @_; return ('ldr', "x0, [sp, #$slot]") if $op eq 'mov' && $args =~ /^x0,\s*x11$/; return; }]
	);
	for my $case (@cases) {
		my @changed = map { [@$_] } @$code;
		my $edits = 0;
		for my $instruction (@changed) {
			my @replacement = $case->[1]->($instruction->[1], $instruction->[2]);
			if (@replacement) { @$instruction[1, 2] = @replacement; $edits++; }
		}
		die "control did not mutate $case->[0]\n" unless $edits;
		die "accepted $case->[0]\n" if eval { verify(\@changed, \@registers, 0); 1 };
	}
	print "loop cache proof controls: four malformed transfers/orders rejected\n";
	exit;
}

my ($file, $register_list, $stack_target) = @ARGV;
die "usage: loop-cache-homes.pl DISASSEMBLY x11[,x12...] [stack-target]\n" unless defined($register_list);
my @registers = split /,/, $register_list;
die "invalid cached registers\n" unless @registers && !grep { !/^x1[1-5]$/ } @registers;
my $code = read_code($file);
eval { verify($code, \@registers, $stack_target); 1 } or die "$file: $@";
