require 'csv'
root = File.dirname(__FILE__)
path = '/Users/orb/src/meh/bench/gzip/results/stream-short-copy-2026-10-18/README.md'
text = File.read(path).split("\n## Final results\n", 2).first
text += <<~TEXT

  ## Final results

  The final candidate has 75 paired runs per input in both modes. Every input's
  paired 95% interval is below zero against both baseline controls. No repeatable
  loss remains. Earlier rejected variants' ambiguous or positive results receive
  375-run checks; the final candidate has no ambiguous timing cell requiring an
  extension. These results describe this machine and these inputs.

  Ordinary mixed decoding takes 4.4% less time and repeated text 5.9%; joined-task
  streaming takes 11.0% and 14.4% less respectively. Periodic inputs save
  66.6–70.4% ordinarily and 76.2–78.1% inside a coroutine. Stored random input
  saves 0.6% ordinarily and 2.0% inside a coroutine.

  Ordinary process RSS medians rise 16 KiB on all 22 inputs. Coroutine medians
  are unchanged on mixed/text/periodic inputs, rise 16 KiB on random input and
  fall 16 KiB on the other corpora. These page-sized process observations do not
  establish a general heap saving. They accompany a 32-byte reader-frame increase
  and no new heap allocation or larger buffer.
TEXT
%w[final-confirmed coroutine-final-confirmed].each do |prefix|
	rows = CSV.read(root + '/' + prefix + '-baseline-candidate-paired.tsv', headers: true, col_sep: "\t")
	control = CSV.read(root + '/' + prefix + '-control-candidate-paired.tsv', headers: true, col_sep: "\t")
	abort 'wrong input count' unless rows.length == 22 && control.length == 22
	rows.each do |row|
		other = control.find { |entry| entry[0] == row[0] }
		abort "non-improvement: #{row[0]}" unless row[6].to_f < 0 && other && other[6].to_f < 0
	end
	text += prefix.start_with?('coroutine') ? "\n### Joined coroutine task\n\n" : "\n### Ordinary streaming\n\n"
	text += "| Input | Before (ms) | After (ms) | Time change | RSS change (KiB) |\n| --- | ---: | ---: | ---: | ---: |\n"
	rows.each do |row|
		text += "| #{File.basename(row[0])} | #{format('%.3f', row[1].to_f / 1e6)} | #{format('%.3f', row[2].to_f / 1e6)} | #{format('%.2f', row[3].to_f)}% | #{(row[10].to_i - row[9].to_i) / 1024} |\n"
	end
	text += "\n[Paired baseline comparison](#{prefix}-baseline-candidate-paired.tsv),\n[duplicate-control comparison](#{prefix}-control-candidate-paired.tsv),\n[baseline/control comparison](#{prefix}-baseline-control-paired.tsv).\n"
end
text += <<~TEXT

  ## Evidence

  [The archive](evidence.tar.gz) retains all valid raw samples, configurations,
  source/compiler/input guards, trial snapshots, scripts, validation logs and
  disassembly. Deliberately marked `.invalid` stale-build files are retained for
  transparency and excluded from every result and count. Final timing cohorts
  are `final-confirmed` and `coroutine-final-confirmed`; earlier `direct-*`
  cohorts belong to the rejected match-only version, not the retained code.
  [Sample counts](sample-counts.tsv), [input identities](inputs.tsv),
  [executable identities](code-identities.tsv) and
  [unchanged control sections](unchanged-sections.tsv) are also available directly.
  [SHA256SUMS](SHA256SUMS) covers every published file except the manifest itself.
TEXT
File.write(path, text)
puts 'final tables and acceptance checks written'
