root=File.dirname(__FILE__)
s=File.read(root+'/inflate-baseline.meh')
class_body=<<'MEH'
// Keep the RFC length/distance tables together for all blocks in a member.
class dfdeflateInflateTables
{
	lbase:[]int64
	lextra:[]int64
	dbase:[]int64
	dextra:[]int64
	fn init()
	{
		self.lbase = dfdeflateLengthBase()
		self.lextra = dfdeflateLengthExtra()
		self.dbase = dfdeflateDistBase()
		self.dextra = dfdeflateDistExtra()
	}
}

MEH
s.sub!('// dfdeflateInflateCodes runs',class_body+'// dfdeflateInflateCodes runs')
s.sub!('out:[]byte, lbase:[]int64, lextra:[]int64, dbase:[]int64, dextra:[]int64, limit:int64) error','out:[]byte, tables:dfdeflateInflateTables, limit:int64) error')
s.sub!("\tbraddr = rawAddr(br)","\tlbase = tables.lbase\n\tlextra = tables.lextra\n\tdbase = tables.dbase\n\tdextra = tables.dextra\n\tbraddr = rawAddr(br)")
s.sub!('fn dfdeflateInflateDynamic(br:dfdeflateBitReader, out:[]byte, limit:int64) error','fn dfdeflateInflateDynamic(br:dfdeflateBitReader, out:[]byte, tables:dfdeflateInflateTables, limit:int64) error')
s.sub!('dfdeflateInflateCodes(br, lit, dist, out, dfdeflateLengthBase(), dfdeflateLengthExtra(), dfdeflateDistBase(), dfdeflateDistExtra(), limit)','dfdeflateInflateCodes(br, lit, dist, out, tables, limit)')
s.sub!("\tlbase = dfdeflateLengthBase()\n\tlextra = dfdeflateLengthExtra()\n\tdbase = dfdeflateDistBase()\n\tdextra = dfdeflateDistExtra()", "\ttables = new dfdeflateInflateTables")
s.sub!('dfdeflateInflateCodes(br, dfdeflateFixedLit, fixedDist, out, lbase, lextra, dbase, dextra, limit)','dfdeflateInflateCodes(br, dfdeflateFixedLit, fixedDist, out, tables, limit)')
s.sub!('dfdeflateInflateDynamic(br, out, limit)','dfdeflateInflateDynamic(br, out, tables, limit)')
File.write(root+'/inflate-tables.meh',s)
File.write(root+'/stdlib/deflate/inflate.meh',s)
