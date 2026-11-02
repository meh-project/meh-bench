root=File.dirname(__FILE__)
p="#{root}/check.c"; s=File.read(p)
s=s.sub('int64_t match128(uint64_t, int64_t, int64_t, int64_t);', "int64_t match64batch(uint64_t,int64_t,int64_t,int64_t);\nint64_t match128batch(uint64_t,int64_t,int64_t,int64_t);\nint64_t match128prefix(uint64_t,int64_t,int64_t,int64_t);")
a=s.index("\tint64_t a = match64"); b=s.index("\t++cases;",a)
abort 'missing check body' unless a && b
s[a...b]=<<'C'
	int64_t (*functions[])(uint64_t,int64_t,int64_t,int64_t)={match64,match64batch,match128batch,match128prefix};
	for (unsigned i=0;i<4;++i) {
		int64_t result=functions[i]((uint64_t)(uintptr_t)data,position,candidate,limit);
		if (result!=expected) {
			fprintf(stderr,"matcher %u distance %lld limit %lld expected %lld got %lld\n",i,(long long)(position-candidate),(long long)limit,(long long)expected,(long long)result);
			exit(1);
		}
	}
C
s=s.sub('128-bit matcher:', 'batched matcher:')
File.write(p,s)
p="#{root}/kernel.c"; s=File.read(p)
s=s.gsub(/\bmatch128u\b/,'match128batch').gsub(/\bmatch128\b/,'match64batch')
s=s.sub('static uint64_t now(void)', "int64_t match128prefix(uint64_t,int64_t,int64_t,int64_t);\nstatic uint64_t now(void)")
s=s.sub('mode>2','mode>3').sub('else { LOOP(match128batch); }', "else if (mode==2) { LOOP(match128batch); }\n\telse { LOOP(match128prefix); }")
File.write(p,s)
p="#{root}/kernel-measure.rb"; s=File.read(p)
s=s.sub('variants=%w[c64 neon128 neon128u]','variants=%w[c64 wordbatch neonbatch neonprefix]').sub('(0...3)','(0...4)').sub('rotate(round%3)','rotate(round%4)')
File.write(p,s)
