require 'fileutils'
require 'digest'
root=File.dirname(__FILE__)
repo='/Users/orb/src/meh'
stage=root+'/publication/raw-offsets-2026-10-19'
evidence=root+'/publication-evidence'
FileUtils.mkdir_p([stage,evidence])
copy=->(source,destination) { FileUtils.mkdir_p(File.dirname(destination)); FileUtils.cp(source,destination) }
# A whitelist prevents caches, programmes, inputs and temporary outputs entering evidence.
Dir[root+'/*'].select { |p| File.file?(p) && p.match?(/\.(rb|sh|log|asm|sha256|diff|md|txt)\z/) && !p.end_with?('publication-README.md') }.each { |p| copy.call(p,evidence+'/'+File.basename(p)) }
%w[wrapper coroutine.meh raw-coroutine.meh inputs.tsv program-identities.tsv code-identities.tsv kernel-code.tsv].each { |name| copy.call(root+'/'+name,evidence+'/'+name) if File.file?(root+'/'+name) }
Dir[root+'/stdlib/**/*'].select { |p| File.file?(p) }.each { |p| copy.call(p,evidence+'/'+p.delete_prefix(root+'/')) }
Dir[repo+'/mehc/**/*'].select { |p| File.file?(p) && p.end_with?('.meh') }.each { |p| copy.call(p,evidence+'/candidate-compiler/'+p.delete_prefix(repo+'/')) }
fixtures={'memory'=>repo+'/bench/gzip/compare/meh/decompress.meh','stream'=>repo+'/bench/gzip/compare/meh/gunzip_stream.meh','compress'=>repo+'/bench/gzip/compare/meh/compress.meh','raw-volatile'=>repo+'/tests/toolchain/fixtures/raw_volatile_roundtrip.meh','exact-coroutine'=>root+'/exact-fixture/exact-coroutine.meh'}
fixtures.each { |name,path| copy.call(path,evidence+'/fixtures/'+name+'.meh') }
Dir[root+'/fixpoint/*'].select { |p| File.file?(p) && p.match?(/\.(log|sha256)\z/) }.each { |p| copy.call(p,evidence+'/fixpoint/'+File.basename(p)) }
Dir[root+'/*.tsv',root+'/*-config.txt',root+'/*-sources.sha256'].each { |p| copy.call(p,stage+'/'+File.basename(p)) }
copy.call(root+'/publication-README.md',stage+'/README.md')
copy.call(root+'/reviewed-production.diff',stage+'/production.diff')
copy.call(root+'/reviewed-production.sha256',stage+'/production.sha256')
copy.call(root+'/reviewed-compilers.sha256',stage+'/compilers.sha256')
archive=stage+'/evidence.tar.gz'
abort 'archive failed' unless system('/usr/bin/tar','-czf',archive,'-C',evidence,'.')
files=Dir[stage+'/**/*'].select { |p| File.file?(p) && File.basename(p)!='SHA256SUMS' }.sort
File.write(stage+'/SHA256SUMS',files.map { |p| Digest::SHA256.file(p).hexdigest+'  '+p.delete_prefix(stage+'/')+"\n" }.join)
puts 'Staged '+files.length.to_s+' published files at '+stage
puts 'Evidence sources/logs/scripts: '+Dir[evidence+'/**/*'].count { |p| File.file?(p) }.to_s
