out=File.dirname(__FILE__)
old=File.read(out+'/original.meh');new=File.read(out+'/stdlib/runtime/coro_arena.meh')
def function(s,name)
 start=s.index("fn #{name}(") or raise "missing #{name}"
 brace=s.index('{',start);depth=1;i=brace+1
 while depth>0
  depth+=1 if s[i]=='{';depth-=1 if s[i]=='}';i+=1
 end
 s[start...i]+"\n"
end
preamble=old[old.index('const coroArenaDefaultSize')...old.index('fn coroArenaPack')]
s=preamble+%w[coroArenaPack coroArenaGrow coroArenaClassInfo].map { |f| function(old,f) }.join("\n")
s+=function(old,'coroArenaRawTake').sub('fn coroArenaRawTake(','fn originalTake(')
s+=function(new,'coroArenaRawTake').sub('fn coroArenaRawTake(','fn candidateTake(')
s+=File.read(out+'/unit-support.meh')
s=s.gsub('coroArena','probeArena').gsub('coroLock','probeLock').gsub('coroMem','probeMem')
s=s.gsub('meh_native_page_size','mock_page_size')
s=s.gsub(/^fn /,"@unsafe\nfn ")
File.write(out+'/unit.meh',s)
