b=File.expand_path('../../worktrees/arm64-declared-names',__dir__)
p=b+'/tests/toolchain/fixtures/arm64_class_lookup_unit.meh'
s=File.read(p).sub("class SType { name:string }\n",'')
s=s.sub('class Arm64State { structInfos:map[string]StructInfo; classFallbacks:map[string]StructInfo; classFallbacksEnabled:bool }', <<'MEH'.strip)
class InterfaceInfo { line:int64 }
class Arm64State
{
 structInfos:map[string]StructInfo
 classTypes:map[string]bool
 interfaces:map[string]InterfaceInfo
 classFallbacks:map[string]StructInfo
 classFallbacksEnabled:bool
 declaredNames:map[string]Arm64DeclaredName
 declaredNamesEnabled:bool
}
MEH
s=s.gsub('t = new SType', 't = new SType(TK.Struct, 0, "")')
s=s.sub('\tprintln("class lookup oracle passed")', '\tprintln("class lookup oracle passed")') if false
s=s.sub("\tprintln(\"class lookup oracle passed\")", "\tcheckDeclaredNames()\n\tprintln(\"class lookup oracle passed\")")
File.write(p,s)
original=File.read(File.expand_path('../../../mehc/arm64_backend.meh',__dir__))
a=original.index('fn arm64DeclaredType(');z=original.index('fn arm64NumericResult(',a)
raise 'old oracle extraction' unless a && z
File.open(p,'a'){|f|f.puts original[a...z].gsub('arm64DeclaredType(', 'oldDeclaredType(')}
