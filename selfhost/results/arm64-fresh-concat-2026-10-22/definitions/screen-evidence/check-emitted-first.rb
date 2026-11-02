out = ARGV.fetch(0)
counts = {}
%w[baseline candidate].each do |role|
 text = File.read(out+'/'+role+'/assembly.s')
 body = text.split(/^_mehfn\.operatorChain:\n/,2).fetch(1).split(/^\.globl /,2).first
 concat = body.scan(/\bbl _mehfn\.strConcat\b/).size
 append = body.scan(/\bbl _mehfn\.strAppend\b/).size
 counts[role] = [concat,append]
 puts role+': operatorChain concat='+concat.to_s+' append='+append.to_s
end
raise 'baseline chain operations' unless counts.fetch('baseline') == [12,0]
raise 'candidate consumes only fresh left chains' unless counts.fetch('candidate') == [7,5]
