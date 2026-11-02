require 'fileutils';require 'json'
b=File.expand_path(__dir__)
out=b+'/micro'
raise 'micro output exists' if File.exist?(out)
FileUtils.mkdir_p(out+'/fixture')
original=File.read(b+'/original-search.meh')[/fn indexOfSequence\[T\].*?(?=\/\/ RindexOf)/m] or raise 'old helper absent'
candidate=File.read(b+'/candidate-search.meh')[/fn indexOfSequence\[T\].*?(?=\/\/ RindexOf)/m] or raise 'new helper absent'
s=original.sub('fn indexOfSequence[T]','fn oldSequence[T]')+candidate.sub('fn indexOfSequence[T]','fn newSequence[T]')
s+=<<'MEH'
fn main() int64
{
	if len(argv) != 6 { ret 2 }
	mode = argv[0]
	repeats = atoi(argv[1])
	from = atoi(argv[2])
	hay = argv[3]
	needle = argv[4]
	want = atoi(argv[5])
	if repeats <= 0 { ret 2 }
	sum:int64 = 0
	if mode == "old"
	{
		for i = 0; i < repeats; i += 1 { sum += oldSequence(hay, from, needle) }
	}
	else if mode == "new"
	{
		for i = 0; i < repeats; i += 1 { sum += newSequence(hay, from, needle) }
	}
	else { ret 2 }
	println("{}", sum)
	if sum != want * repeats { ret 3 }
	ret 0
}
MEH
File.write(out+'/fixture/main.meh',s)
cases=[
 ['empty','',0,'abcdefgh',-1],
 ['too-long','abc',0,'abcdefgh',-1],
 ['past-end','a'*32,33,'aaaa',-1],
 ['exact','abcdefgh',0,'abcdefgh',0],
 ['head','abcdefgh'+'a'*248,0,'abcdefgh',0],
 ['tail','a'*248+'abcdefgh',0,'abcdefgh',248],
 ['miss','a'*256,0,'abcdefgh',-1],
 ['short-control','abcdefgh',0,'a',0]
].map { |name,hay,from,needle,want| {name:name,hay:hay,from:from,needle:needle,want:want,repeats:50000} }
File.write(out+'/cases.json',JSON.pretty_generate(cases)+"\n")
