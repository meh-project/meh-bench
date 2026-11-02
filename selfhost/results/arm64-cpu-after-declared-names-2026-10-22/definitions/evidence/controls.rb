require_relative 'read-profile'
require 'tmpdir'
require 'rexml/document'

base = File.expand_path(__dir__)
a, b, result = File.read(base + '/probe.stdout').split.map { |value| Integer(value) }
# Independent affine recurrence exponentiation modulo 2^64.
mask = (1 << 64) - 1
multiplier, increment, value, steps = 1664525, 1013904223, 1, (a + b) * 10000
while steps > 0
	value = (multiplier * value + increment) & mask if steps.odd?
	increment = (increment * (multiplier + 1)) & mask
	multiplier = (multiplier * multiplier) & mask
	steps >>= 1
end
raise 'probe checksum mismatch' unless value == result
targets = REXML::XPath.match(REXML::Document.new(File.read(base + '/probe-toc.xml')), '/trace-toc/run/info/target/process')
raise 'ambiguous or failed probe target' unless targets.size == 1 && targets[0].attributes['name'] == 'probe' && targets[0].attributes['return-exit-status'] == '0'
probe = ProfileReader.new(base + '/probe.xml', 'probe', Integer(targets[0].attributes['pid'])).run
raise 'unexpected CPU sample coverage' unless (5700..6300).cover?(probe.samples)
raise 'unexpected A attribution' unless (64.0..69.0).cover?(100.0 * probe.inclusive.fetch(['probe','hot_a']) / probe.total)
raise 'unexpected B attribution' unless (31.0..36.0).cover?(100.0 * probe.inclusive.fetch(['probe','hot_b']) / probe.total)
raise 'cold or idle CPU charged' if probe.inclusive.keys.any? { |key| key[1].match?(/cold_unused|sleep/) }
raise 'hot caller chains missing' unless probe.chains.values.sum > 5500

schema = '<schema name="time-profile"/>'
row = '<row><sample-time>1</sample-time><thread/><process id="1" fmt="p (7)"><pid>7</pid></process><core/><thread-state id="2">Running</thread-state><weight id="3">100</weight><tagged-backtrace id="4"><frame id="5" name="leaf"><binary id="6" name="p"/></frame><frame id="7" name="caller"><binary ref="6"/></frame><frame ref="7"/></tagged-backtrace></row>'
refrow = '<row><sample-time>2</sample-time><thread/><process ref="1"/><core/><thread-state ref="2"/><weight ref="3"/><tagged-backtrace ref="4"/></row>'
missing = refrow.sub('<tagged-backtrace ref="4"/>', '<sentinel/>')
waiting = refrow.sub('<thread-state ref="2"/>','<thread-state>Waiting</thread-state>')
foreign = refrow.sub('<process ref="1"/>','<process fmt="other (8)"><pid>8</pid></process>')
xml = '<trace-query-result><node>' + schema + row + refrow + missing + waiting + foreign + '</node></trace-query-result>'
Dir.mktmpdir('cpu-reader-controls-', base) do |directory|
	path = directory + '/input.xml'
	File.write(path, xml)
	reader = ProfileReader.new(path, 'p', 7).run
	raise 'reference, weight, recursion or filtering control failed' unless reader.samples == 3 && reader.total == 300 && reader.missing == 100 && reader.inclusive[['p','caller']] == 200 && reader.leaves[['p','leaf']] == 200
	bad = {
		'absent root' => [xml, 'p', 9],
		'process name' => [xml.sub('fmt="p (7)"', 'fmt="wrong (7)"'), 'p', 7],
		'dangling reference' => [xml.sub('<frame ref="7"/>','<frame ref="999"/>'), 'p', 7],
		'reference type' => [xml.sub('<frame ref="7"/>','<frame ref="3"/>'), 'p', 7],
		'duplicate id' => [xml.sub('id="5"', 'id="3"'), 'p', 7],
		'weight' => [xml.sub('>100</weight>', '>0</weight>'), 'p', 7],
		'backtrace' => [xml.sub('<tagged-backtrace ref="4"/>','<sentinel fmt="unknown"/>'), 'p', 7],
		'ambiguous table' => [xml.sub(schema, schema + schema), 'p', 7],
		'truncated document' => [xml.delete_suffix('</node></trace-query-result>'), 'p', 7]
	}
	bad.each do |label, (contents, process, pid)|
		File.write(path, contents)
		rejected = false
		begin
			ProfileReader.new(path, process, pid).run
		rescue StandardError
			rejected = true
		end
		raise 'accepted invalid control: ' + label unless rejected
		puts label + ': rejected'
	end
end
puts 'Probe checksum, hot/caller attribution, idle/cold exclusion and ten reader controls passed.'
