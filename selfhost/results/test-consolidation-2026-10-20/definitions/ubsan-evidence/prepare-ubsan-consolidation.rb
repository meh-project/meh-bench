require 'digest'
base = '/tmp/meh-arm64-resume-20261020/bloat-review'
source = '/Users/orb/src/meh/tests/toolchain/darwin_arm64_ubsan_test.sh'
text = File.read(source)
old = "\tcheck_success \"$backend\" minimum_literal undefined no"
replacement = "\t# The previous row prepares the runtime; inspect this direct command warm.\n\tverbose=no\n\tif [ \"$backend\" = darwin-arm64 ]; then verbose=yes; fi\n\tcheck_success \"$backend\" minimum_literal undefined \"$verbose\""
raise 'missing minimum-literal row' unless text.scan(old).size == 1
text.sub!(old, replacement)
old_tail = "\n# Inspect the direct command in this same successful UBSan build.\ncheck_success darwin-arm64 safe_arithmetic undefined yes\n"
raise 'missing duplicate direct invocation' unless text.include?(old_tail)
text.sub!(old_tail, '')
File.write("#{base}/darwin_arm64_ubsan_consolidated.sh", text)
File.write("#{base}/ubsan-consolidation-inputs.sha256", "#{Digest::SHA256.file(source).hexdigest}  #{source}\n#{Digest::SHA256.hexdigest(text)}  #{base}/darwin_arm64_ubsan_consolidated.sh\n")
