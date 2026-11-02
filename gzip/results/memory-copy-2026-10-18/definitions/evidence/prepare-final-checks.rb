root=File.dirname(__FILE__)
s=File.read('tests/gzip/gzip_differential_test.sh')
s.sub!('ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)','ROOT=/Users/orb/src/meh')
s=s.lines.reject { |l| l.start_with?('bash "$ROOT/tests/gzip/') }.join
File.write(root+'/codec-core.sh',s)
s=File.read(root+'/verify.sh').gsub('"tests/gzip/$suite.sh"','"tests/gzip/$suite.sh"')
s.sub!('for suite in gzip_differential_test gzip_tar_test; do','for suite in codec-core gzip_tar_test; do')
s.sub!('log="$out/$backend-$suite.log"','log="$out/final-$backend-$suite.log"')
s.sub!('if ! bash "tests/gzip/$suite.sh" "$out/wrapper" > "$log" 2>&1; then cat "$log"; exit 1; fi', 'script="tests/gzip/$suite.sh"; if [[ $suite == codec-core ]]; then script="$out/codec-core.sh"; fi
  if ! bash "$script" "$out/wrapper" > "$log" 2>&1; then cat "$log"; exit 1; fi')
s += "if ! bash tests/gzip/inflate_copy_test.sh \"$out/wrapper\" > \"$out/final-guarded.log\" 2>&1; then cat \"$out/final-guarded.log\"; exit 1; fi\ncat \"$out/final-guarded.log\"\n"
File.write(root+'/verify-final.sh',s)
s=File.read(root+'/final-build.sh').gsub('final-build','leaf-final-build').gsub('"$out/production"','"$out/production-final"').gsub('"$out/production-symbols"','"$out/production-final-symbols"').gsub('compress-production','compress-final')
s += 'build "$out/coroutine/main.meh" --strip=never -o "$out/coroutine-final-symbols"'+"\n"
File.write(root+'/leaf-final-build.sh',s)
