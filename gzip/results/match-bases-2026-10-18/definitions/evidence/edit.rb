repo='/Users/orb/src/meh'
%w[deflate gzip].each do |mod|
 file="#{repo}/stdlib/#{mod}/match.meh"
 name=mod=='deflate' ? 'dfdeflateMatchLenRaw' : 'matchLenRaw'
 source=File.read(file)
 old=source[/^fn #{name}\(.*?^\}/m]
 abort "missing #{name}" unless old
 fresh=old.sub("\tdist = pos - off", "\t// Immutable input permits the same direct comparison at overlapping distances.\n\tcurrent = items + uint(pos)\n\tcandidate = items + uint(off)")
 fresh=fresh.gsub(/rawLoad64\(items, pos \+ l( \+ \d+)?\)/) { "rawLoad64(current, l#{$1})" }
 fresh=fresh.gsub(/rawLoad64\(items, off \+ l( \+ \d+)?\)/) { "rawLoad64(candidate, l#{$1})" }
 a=fresh.index("\tfor l < limit\n")
 b=fresh.index("\tret l\n",a)
 abort 'missing byte tail' unless a && b
 fresh[a...b]="\tfor l < limit\n\t{\n\t\tif rawLoad8(current, l) != rawLoad8(candidate, l) { break }\n\t\tl = l + 1\n\t}\n"
 File.write(file,source.sub(old,fresh))
end
