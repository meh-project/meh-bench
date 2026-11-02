#!/bin/bash
set -euo pipefail
out=/tmp/meh-gzip-insert-range-20261018
INPUT_FILTER='xargs.1' ROUNDS=375 RESULT=tiny ruby "$out/measure.rb" > "$out/tiny.log" 2>&1
INPUT_FILTER='xargs.1' ROUNDS=375 RESULT=tiny-control ruby "$out/control.rb" > "$out/tiny-control.log" 2>&1
ruby - "$out" <<'RUBY'
root=ARGV.fetch(0)
s=File.read("#{root}/report.rb")
s=s[0...s.index('summarise("#{root}/confirmed')]
eval(s,TOPLEVEL_BINDING)
summarise("#{root}/tiny-samples.tsv","#{root}/tiny-paired-summary.tsv",%w[base fast])
summarise("#{root}/tiny-control-samples.tsv","#{root}/tiny-control-paired-summary.tsv",%w[base fast])
puts File.read("#{root}/tiny-paired-summary.tsv")
puts File.read("#{root}/tiny-control-paired-summary.tsv")
RUBY
