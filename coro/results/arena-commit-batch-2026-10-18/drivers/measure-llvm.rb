p=File.dirname(__FILE__)
s=File.read(p+'/measure.rb').gsub('/timing','/llvm-timing').sub('%w[numeric_leaf fanout spawnwarm]','%w[spawnwarm]').sub('/BUILD-DONE','/LLVM-BUILD-DONE').sub('#{fixture}-#{variant}")','#{fixture}-llvm-#{variant}")').sub('/programs.sha256','/llvm-programs.sha256')
File.write(p+'/measure-llvm-runner.rb',s)
load p+'/measure-llvm-runner.rb'
