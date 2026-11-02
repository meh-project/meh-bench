root=File.dirname(__FILE__)
s=File.read('/Users/orb/src/meh/tests/gzip/match_insert.meh')
extra=<<'MEH'
	// Logical positions cross signed and unsigned 32-bit boundaries. Bias the
	// base address so the same guarded allocation backs each logical range.
	for bias = [2147483646, 4294967292, 4294967296, 8589934595]
	{
		for size = [8, 16, 258]
		{
			allocation = gzipGuardAlloc(uint64(size))
			if allocation == 0 { exit(2) }
			for i = 0; i < size; i += 1 { rawStore8(allocation, i, (i * 13) & 255) }
			items = allocation - uint(bias)
			for start = [0, 1, size - 7]
			{
				referenceInsert(items, bias + start, bias + size, bias + size, h, p)
				dfdeflateMatchInsertRange(items, bias + start, bias + size, bias + size, ah, ap)
				compareTables(h, ah, len(head), bias + start, bias + size, bias + size)
				compareTables(p, ap, len(prev), bias + start, bias + size, bias + size)
				cases += 1
			}
			gzipGuardFree(allocation)
		}
	}
MEH
abort 'missing output' unless s.include?("\tprintln(\"match insert:")
s=s.sub("\tprintln(\"match insert:", extra+"\tprintln(\"match insert:")
File.write("#{root}/match_insert_biased.meh",s)
