require 'digest';require 'open3'
b=File.expand_path(__dir__)
old=File.expand_path('../arm64-class-fallback',b)
a=old+'/measurements.tar.gz'
raise 'accepted harness archive' unless Digest::SHA256.file(a).hexdigest=='f2ecffa897fec0a91d40b7d416205e39932865dedcef87cc8ac8dd493646fd90'
t,e,s=Open3.capture3('tar','-xOf',a,'measurements.payload.sha256');raise e unless s.success?
h=t.lines.find{|l|l.end_with?('  compare-builders.sh'+"\n")} || raise('archived harness missing')
raise 'harness changed' unless Digest::SHA256.file(old+'/compare-builders.sh').hexdigest==h.split.first
source=File.read(old+'/compare-builders.sh').sub('ROOT="/Users/orb/src/meh/.bench-work/worktrees/arm64-class-fallback"','ROOT="/Users/orb/src/meh"')
File.write(b+'/compare-builders.sh',source)
