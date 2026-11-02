tree = '/tmp/meh-arm64-zero-branches-20261020'
file = tree + '/bench/darwin-arm64/local_scalar_local_cache.meh'
source = File.read(file)
raise 'already extended' if source.include?('fn zeroWidths')
types = %w[int8 uint8 int16 uint16 int32 uint32 int64 uint64]
parameters = types.each_with_index.map { |type, i| "v#{i}:#{type}" }.join(', ')
helper = "// Two truth-table bits per signed/unsigned width: zero=01, nonzero=10.\nfn zeroWidths(#{parameters}) int64\n{\n\tresult:int64 = 0\n"
types.each_index do |i|
	helper += "\tif v#{i} == 0 { result += #{1 << (i * 2)} }\n"
	helper += "\tif 0 != v#{i} { result += #{2 << (i * 2)} }\n"
end
helper += <<~'MEH'
	ret result
}

zeroEffectCount:int64 = 0
fn zeroEffectValue(value:int64) int64
{
	zeroEffectCount += 1
	ret value
}

fn zeroEffectBranches(value:int64) int64
{
	result:int64 = 0
	if (zeroEffectValue(value)) == (0) { result += 1 }
	if (0) != (zeroEffectValue(value)) { result += 2 }
	ret result
}

fn zeroExpression(value:int64) int64
{
	if ((value - 1)) == 0 { ret 1 }
	ret 2
}

fn zeroFloatFallback(value:float64) int64
{
	if value == 0 { ret 1 }
	ret 2
}

fn zeroNonzeroFallback(value:int64) int64
{
	if value == 1 { ret 1 }
	ret 2
}

MEH
raise 'main anchor differs' unless source.scan('fn main() int64').size == 1
source.sub!('fn main() int64', helper + 'fn main() int64')
arguments = types.map { |type| "#{type}(values[i])" }.join(', ')
checks = <<~MEH
	values:int64[] = [0, 1, -1, 256, 65536, 4294967296, -9223372036854775808, 9223372036854775807]
	expected:int64[] = [0x5555, 0xAAAA, 0xAAAA, 0xAAA5, 0xAA55, 0xA555, 0xA555, 0xAAAA]
	for i = 0; i < len(values); i += 1
	{
		if zeroWidths(#{arguments}) != expected[i] { println("zero width row " + i.str()); ret 7 }
	}
	if zeroEffectBranches(0) != 1 or zeroEffectBranches(1) != 2 or zeroEffectBranches(-1) != 2 or zeroEffectCount != 6 { ret 8 }
	if zeroExpression(0) != 2 or zeroExpression(1) != 1 or zeroExpression(2) != 2 { ret 9 }
	if zeroFloatFallback(0.0) != 1 or zeroFloatFallback(-0.0) != 1 or zeroFloatFallback(1.0) != 2 { ret 10 }
	if zeroNonzeroFallback(0) != 2 or zeroNonzeroFallback(1) != 1 or zeroNonzeroFallback(-1) != 2 { ret 11 }
MEH
checks = checks.lines.map { |line| "\t" + line }.join
source.sub!("\tprintln(\"scalar local cache ok\")", checks + "\tprintln(\"scalar local cache ok\")")
File.write(file, source)
