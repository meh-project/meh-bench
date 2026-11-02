b=File.expand_path(__dir__)
root=File.expand_path('../../worktrees/strings-no-match',b)
raise 'baseline not verified' unless File.file?(b+'/BASELINE-DONE')
original=File.read(b+'/original-search.meh')[/fn indexOfSequence\[T\].*?(?=\/\/ RindexOf)/m] or raise 'original helper absent'
candidate=File.read(root+'/stdlib/strings/search.meh')[/fn indexOfSequence\[T\].*?(?=\/\/ RindexOf)/m] or raise 'candidate helper absent'
fixture=File.read(root+'/tests/toolchain/strpkg.meh')+"\n"+original.sub('fn indexOfSequence[T]','fn originalSequence[T]')+candidate.sub('fn indexOfSequence[T]','fn candidateSequence[T]')
fixture+=<<'MEH'
fn naiveSequence[T](hay:T, from:int64, needle:T) int64
{
	if len(needle) == 0 { ret from }
	if from < 0 { from = 0 }
	for at = from; at <= len(hay) - len(needle); at += 1
	{
		matched = true
		for j = 0; j < len(needle); j += 1
		{
			if hay[at + j] != needle[j] { matched = false; break }
		}
		if matched { ret at }
	}
	ret -1
}
fn testNoMatchOracle(t:test.Tester)
{
	lengths = [0, 1, 2, 3, 4, 7, 8, 9, 15, 16, 17, 31, 32, 33, 63, 64, 65, 127, 256]
	checks = 0
	for hl = lengths
	{
		hay = bytes(hl)
		for i = 0; i < hl; i += 1 { hay[i] = byte((i * 131 + hl) % 256) }
		for nl = lengths
		{
			for mode = 0; mode < 4; mode += 1
			{
				needle = bytes(nl)
				for i = 0; i < nl; i += 1 { needle[i] = byte((i * 97 + nl) % 256) }
				if nl <= hl
				{
					start = 0
					if mode == 1 { start = hl - nl }
					if mode == 2 { start = (hl - nl) / 2 }
					for i = 0; i < nl; i += 1 { needle[i] = hay[start + i] }
					if mode == 3 and nl > 0 { needle[nl / 2] = byte((int(needle[nl / 2]) + 1) % 256) }
				}
				s = str(hay); pattern = str(needle)
				for from = [-1, 0, 1, 7, hl, hl + 1, 9223372036854775807, -9223372036854775808]
				{
					want = naiveSequence(hay, from, needle)
					if originalSequence(hay, from, needle) != want or candidateSequence(hay, from, needle) != want or
						originalSequence(s, from, pattern) != want or candidateSequence(s, from, pattern) != want
					{
						t.expect(false, "search lengths/mode/from " + hl.str() + "/" + nl.str() + "/" + mode.str() + "/" + from.str()); ret
					}
					checks += 1
				}
			}
		}
	}
	t.equal(checks, 11552, "both actual generic helpers match independent scan for strings and byte lists")
	empty:string; missing:[]byte
	for from = [-9223372036854775808, -1, 0, 9223372036854775807]
	{
		t.equal(candidateSequence(empty, from, empty), from, "default empty string preserves original from")
		t.equal(candidateSequence(missing, from, missing), from, "nil byte list preserves original from")
	}
}
MEH
File.write(b+'/focused.meh',fixture)
