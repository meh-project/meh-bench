root=File.dirname(__FILE__)
helper=File.read(root+'/short-helper.meh')
helper=helper.sub('fn gzipInflateShortMatch(window:uint64, dst:uint64, windowPos:int64, amount:int64, distance:int64)', 'fn gzipInflateShortMatch(window:uint64, dst:uint64, match:int64)')
helper=helper.sub("\tcopyDistance:int64 = 8", "\t// Low 15 bits hold the ring cursor, then nine amount bits and distance.\n\t// Three arguments preserve the caller's existing scratch-frame size.\n\twindowPos = match & 32767\n\tamount = (match >> 15) & 511\n\tdistance = match >> 24\n\tcopyDistance:int64 = 8")
helper=helper.gsub(/\bmatch\b/,'copyBits')
source=File.read(root+'/incremental-baseline.meh')
source=source.sub('// GzipInflateState is the persistent state',helper+'// GzipInflateState is the persistent state')
first=source.index("\t\tif distance >= 8\n")
last=source.index("\t\tfor done < amount",first)
abort 'word block missing' unless first && last
word=source[first...last]
word=word.sub("\t\tif distance >= 8\n\t\t{\n", "\t\telse\n\t\t{\n")
dispatch="\t\tif distance < 8\n\t\t{\n\t\t\tif amount >= 32\n\t\t\t{\n\t\t\t\tgzipInflateShortMatch(windowItems, dst + uint(at), windowPos | (amount << 15) | (distance << 24))\n\t\t\t\tdone = amount\n\t\t\t\twindowPos = (windowPos + amount) & 32767\n\t\t\t}\n\t\t}\n"
source[first...last]=dispatch+word
File.write(root+'/incremental-packed.meh',source)
File.write('/Users/orb/src/meh/stdlib/gzip/incremental.meh',source)
