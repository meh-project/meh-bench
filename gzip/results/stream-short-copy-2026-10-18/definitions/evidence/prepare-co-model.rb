root=File.dirname(__FILE__)
source=File.read('/Users/orb/src/meh/tests/gzip/codec_regressions.meh').split('fn main()',2).first
source+="\nfn RunMatchModel() { streamingMatchCopies(); streamingMatchErrorState(); streamingStoredCopies(); println(\"stream copy metadata: 4560 match and 196 stored coroutine cases passed\") }\n"
source+="fn main() { task = co RunMatchModel(); wait(task) }\n"
File.write(root+'/coroutine-model.meh',source)
