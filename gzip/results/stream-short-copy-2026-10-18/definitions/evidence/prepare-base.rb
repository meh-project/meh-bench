root=File.dirname(__FILE__)
source=File.read(root+'/incremental-packed-locals.meh')
first=source.index("\tfn emitMatch(")
last=source.index("\tfn emitStored(",first)
abort 'emitter missing' unless first && last
body=source[first...last]
body=body.sub("\t\tdst = rawLoadPtr(rawAddr(buf), 24)", "\t\tdst = rawLoadPtr(rawAddr(buf), 24)\n\t\tdst = dst + uint(at)")
body=body.gsub('at + done','done')
body=body.sub("\t\t\t\tcopyDst = dst + uint(at)\n",'')
body=body.sub("\t\t\t\tcopyBits = windowPos | (amount << 15) | (distance << 24)", "\t\t\t\tcopyBits = distance << 9\n\t\t\t\tcopyBits = copyBits | amount\n\t\t\t\tcopyBits = copyBits << 15\n\t\t\t\tcopyBits = copyBits | windowPos")
body=body.sub('gzipInflateShortMatch(windowItems, copyDst, copyBits)','gzipInflateShortMatch(windowItems, dst, copyBits)')
source[first...last]=body
File.write(root+'/incremental-base.meh',source)
File.write('/Users/orb/src/meh/stdlib/gzip/incremental.meh',source)
