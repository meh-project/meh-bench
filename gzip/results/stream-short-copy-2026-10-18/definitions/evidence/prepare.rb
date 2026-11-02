require 'fileutils'
root=File.dirname(__FILE__)
FileUtils.mkdir_p(root+'/stream')
FileUtils.cp_r('/Users/orb/src/meh/stdlib',root+'/stdlib')
FileUtils.cp('/tmp/meh-inflate-lookups-20261018/report.rb',root+'/report.rb')
FileUtils.cp('/tmp/meh-inflate-lookups-20261018/prepare-inputs.rb',root+'/prepare-inputs.rb')
runner=File.read('/tmp/meh-decode-refresh-20261018/measure.rb')
runner=runner.sub("source_paths=", "source_paths=[File.expand_path(__FILE__), '/Users/orb/src/meh/bench/gzip/compare/meh/gunzip_stream.meh', '/tmp/meh-auto-inline-20261018/hygienic/fixpoint/third']+ ")
File.write(root+'/measure.rb',runner)
source=File.read(root+'/stdlib/gzip/incremental.meh')
File.write(root+'/incremental-baseline.meh',source)
marker='// GzipInflateState is the persistent state'
abort 'class marker' unless source.include?(marker)
source=source.sub(marker,File.read(root+'/short-helper.meh')+marker)
marker="\t\t}\n\t\tfor done < amount"
abort 'tail marker' unless source.include?(marker)
source=source.sub(marker,"\t\t}\n\t\telse if amount >= 32\n\t\t{\n\t\t\tgzipInflateShortMatch(windowItems, dst + uint(at), windowPos, amount, distance)\n\t\t\tdone = amount\n\t\t\twindowPos = (windowPos + amount) & 32767\n\t\t}\n\t\tfor done < amount")
File.write(root+'/stdlib/gzip/incremental.meh',source)
File.write(root+'/incremental-short.meh',source)
