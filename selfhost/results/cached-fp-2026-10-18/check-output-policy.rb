require 'fileutils'
require 'open3'
require 'tmpdir'
root='/Users/orb/src/meh'
work='/tmp/meh-codegen-overhaul/coro-loop-cache'
s=File.read(root+'/bench/selfhost/compare-builders.sh')
a=s.index("\tlocal golden=") or raise 'missing policy block'
b=s.index("\n\tprintf ",a) or raise 'missing block end'
block=s[a...b]
out=Dir.mktmpdir('builder-output-policy-',work)
FileUtils.mkdir_p(out)
base=File.read(work+'/compiler-builders-neon/golden.sha256').strip
candidate='46c72b3f2bb0e2a24651e66295243c9dc7f093ab0aca796bfbf839d6c0327759'
script=<<~BASH
#!/usr/bin/env bash
set -euo pipefail
verify_output() {
 local state=$1 variant=$2 digest=$3 sample=1
#{block}
}
out='#{out}/strict'
mkdir "$out"
output_policy=identical
verify_output cold baseline '#{base}'
if verify_output cold candidate '#{candidate}' > "$out/rejected.log" 2>&1; then exit 1; fi
verify_output cold candidate '#{base}'
if verify_output warm baseline '#{candidate}' >> "$out/rejected.log" 2>&1; then exit 1; fi
[[ $(cat "$out/golden.sha256") == '#{base}' ]]
out='#{out}/per-builder'
mkdir "$out"
output_policy=per-builder
verify_output cold baseline '#{base}'
verify_output cold candidate '#{candidate}'
verify_output warm baseline '#{base}'
verify_output warm candidate '#{candidate}'
if verify_output warm baseline '#{candidate}' > "$out/rejected.log" 2>&1; then exit 1; fi
if verify_output warm candidate '#{base}' >> "$out/rejected.log" 2>&1; then exit 1; fi
[[ $(cat "$out/golden-baseline.sha256") == '#{base}' ]]
[[ $(cat "$out/golden-candidate.sha256") == '#{candidate}' ]]
echo 'Strict output equality and independent repeatability gates reject mismatches without changing their goldens'
BASH
path=out+'/check.sh'
File.write(path,script)
output,status=Open3.capture2e('bash',path)
File.write(out+'/check.log',output)
raise "policy validation failed in #{out}: #{output}" unless status.success?
puts output
