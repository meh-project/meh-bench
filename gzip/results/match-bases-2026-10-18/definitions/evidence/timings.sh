#!/bin/bash
set -euo pipefail
out=/tmp/meh-gzip-match-bases-20261018
if ! bash /Users/orb/src/meh/tests/gzip/match_length_test.sh /tmp/meh-auto-inline-20261018/hygienic/fixpoint/third > "$out/match-tail.log" 2>&1; then cat "$out/match-tail.log"; exit 1; fi
ruby "$out/prepare-measure.rb"
ruby - "$out" <<'RUBY'
require 'digest'; require 'fileutils'
root=ARGV.fetch(0)
FileUtils.cp("#{root}/candidate","#{root}/programs/compress-combined")
FileUtils.cp("#{root}/tail","#{root}/programs/compress-tail")
s=File.read("#{root}/measure.rb").sub('variants = %w[base fast]','variants = %w[base combined tail]')
File.write("#{root}/measure-three.rb",s)
File.open("#{root}/sources.sha256",'a') do |f|
 %w[combined tail].each { |v| p="#{root}/programs/compress-#{v}"; f.puts "#{Digest::SHA256.file(p).hexdigest}  #{p}" }
end
RUBY
if ! ROUNDS=75 RESULT=confirmed ruby "$out/measure-three.rb" > "$out/confirmed.log" 2>&1; then cat "$out/confirmed.log"; exit 1; fi
echo 'both source variants confirmed over 75 repeats'
