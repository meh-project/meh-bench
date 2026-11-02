p=File.dirname(__FILE__)
s=File.read(p+'/measure-confirmation.rb')
s=s.sub("Dir.mkdir(out+'/confirmation')","Dir.mkdir(out+'/regressions')").gsub('/confirmation/','/regressions/').gsub('(1..11)','(1..15)')
s=s.sub("%w[numeric_leaf fanout spawnwarm]","%w[fanout spawnwarm]")
s=s.sub("counts.product(families,[1,2,4,10]).each do |count,family,workers|",<<'CODE'.strip)
counts.product(families,[1,2,4,10]).each do |count,family,workers|
    selected = fixture=='fanout' ? workers==4 && count>=10000 : (count==1000 && workers==10) || (count==10000 && workers==4) || (count==100000 && [2,10].include?(workers))
    next unless selected
CODE
File.write(p+'/measure-regressions-runner.rb',s)
load p+'/measure-regressions-runner.rb'
