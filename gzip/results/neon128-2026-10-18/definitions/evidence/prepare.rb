require 'fileutils'; require 'digest'
root='/Users/orb/src/meh'
out=File.dirname(__FILE__)
FileUtils.cp_r("#{root}/stdlib","#{out}/stdlib")
FileUtils.cp("#{root}/stdlib/deflate/match.meh","#{out}/match-baseline.meh")
File.write("#{out}/revision.txt",`git -C #{root} rev-parse HEAD`)
files=Dir.glob("#{out}/stdlib/**/*").select { |p| File.file?(p) }
File.write("#{out}/baseline-sources.sha256",files.sort.map { |p| "#{Digest::SHA256.file(p).hexdigest}  #{p}\n" }.join)
