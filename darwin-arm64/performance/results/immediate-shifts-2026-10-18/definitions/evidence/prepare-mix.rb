r=File.dirname(__FILE__)
mask=(1<<64)-1
expected=(1..4).map do |seed|
 state=seed
 2000000.times do
  state=((state^(state>>30))*0xbf58476d1ce4e5b9)&mask
  state=((state^(state>>27))*0x94d049bb133111eb)&mask
  state^=state>>31
 end
 state
end
File.open("#{r}/fixtures/mix/main.meh",'w') do |f|
 f.puts <<'MEH'
@inc os
fn Mix(seed:uint64) uint64
{
	state = seed
	for i = 0; i < 2000000; i += 1
	{
		state ^= state >> 30
		state *= uint64(0xbf58476d1ce4e5b9)
		state ^= state >> 27
		state *= uint64(0x94d049bb133111eb)
		state ^= state >> 31
	}
	ret state
}
fn Worker(seed:uint64, expected:uint64, done:chan[int64])
{
	if Mix(seed) != expected { eprintln("mix checksum differs"); exit(1) }
	done <- 1
}
fn main()
{
	done = new(chan[int64], 4)
	started = nano()
MEH
 expected.each_with_index { |v,i| f.puts "\ttask#{i} = co Worker(uint64(#{i+1}), uint64(0x#{v.to_s(16)}), done)" }
 f.puts "\ttotal = <-done + <-done + <-done + <-done"
 4.times { |i|f.puts "\twait(task#{i})" }
 f.puts <<'MEH'
	elapsed = nano() - started
	close(done); free(done)
	if total != 4 { exit(2) }
	println("mix 2000000 -> {}", total)
	println("bench_time_ns {}", elapsed)
	println("bench_peak_rss_bytes {}", os.PeakRSS())
}
MEH
end
File.write("#{r}/mix-reference.tsv", "seed\tstate_after_2000000\n"+expected.each_with_index.map { |v,i| "#{i+1}\t#{v}" }.join("\n")+"\n")
