require 'digest'
b = File.expand_path(__dir__)
checks = {
 'emitted-secondResult.asm' => ['_secondResult','strAppend'],
 'emitted-indirectResult.asm' => ['_indirectResult','strAppend'],
 'emitted-io.asm' => ['_mehfn.io.ReadAmount','strAppend'],
 'emitted-duplicateResult.asm' => ['_duplicateResult','strConcat'],
 'baseline-readamount.asm' => ['_mehfn.io.ReadAmount','strConcat'],
 'candidate-readamount.asm' => ['_mehfn.io.ReadAmount','strConcat'],
 'optimised-readamount.asm' => ['_mehfn.io.ReadAmount','strAppend']
}
checks.each do |p,(symbol,call)|
 s = File.read(b+'/'+p)
 raise 'missing function '+p unless s.include?('<'+symbol+'>:')
 calls = s.scan(/\bbl\s+[^\n]*<_mehfn\.(strAppend|strConcat)>/).flatten
 raise 'unexpected lowering '+p unless calls == [call]
 puts p+': '+call
end
File.write(b+'/emitted-inputs.sha256', ([__FILE__] + checks.keys.map { |p| b+'/'+p }).map { |p| Digest::SHA256.file(p).hexdigest+'  '+p+"\n" }.join)
File.write(b+'/EMITTED-DONE', "Exact call-site checks pass: eligible register/indirect/IO returns append; duplicate results concatenate. Stage-one producer retains baseline IO; self-rebuilt producer appends.\n")
