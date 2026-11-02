p=File.expand_path('../../worktrees/arm64-frame-exits/mehc/arm64_backend.meh',__dir__)
s=File.read(p)
changes={
'frameEpilogue = "  ldr x29, [sp, #" + (lrOffset - 8).str() + "]\\n  ldr x30, [sp, #" + lrOffset.str() + "]\\n" + arm64StackAdjust(s.frameSize, false)' => nil
}
# Deferred bodies receive an empty epilogue; they must choose the same marker.
old="\t\tframeEpilogue = \"  ldr x29, [sp, #\" + (lrOffset - 8).str() + \"]\\n  ldr x30, [sp, #\" + lrOffset.str() + \"]\\n\" + arm64StackAdjust(s.frameSize, false)"
raise 'deferred fallback' unless s.scan(old).size==2
s=s.sub(old,old+"\n\t\tif s.optimiseMachine { frameEpilogue = arm64FrameExitMarker }")
old="\t\tepilogue = frameEpilogue"
raise 'main epilogue' unless s.scan(old).size==1
s=s.sub(old,old+"\n\t\tif s.optimiseMachine { epilogue = arm64FrameExitMarker }")
old="\t\t\tmarker = \"// meh local frame exit\\n\"\n\t\t\tprefix = Join(sourcePieces[prologuePiece + 1:], \"\")\n\t\t\tbody = Replace(s.out, frameEpilogue, marker)"
raise 'allocation input' unless s.include?(old)
s=s.sub(old,"\t\t\tprefix = Join(sourcePieces[prologuePiece + 1:], \"\")\n\t\t\tbody = s.out")
old='s.out = Replace(allocation.assembly, marker, restores + frameEpilogue)'
raise 'allocation final' unless s.include?(old)
s=s.sub(old,"frameEpilogue = restores + frameEpilogue\n\t\t\t\ts.out = allocation.assembly")
old='body = Replace(s.out, frameEpilogue, "")'
raise 'compaction input' unless s.include?(old)
s=s.sub(old,'body = s.out')
s=s.sub("\t\t\t\ts.out = Replace(s.out, frameEpilogue, newEpilogue)\n",'')
old='s.out = Replace(s.out, frameEpilogue, arm64StackAdjust(s.frameSize, false))'
raise 'leaf final' unless s.include?(old)
s=s.sub(old,"if s.optimiseMachine { frameEpilogue = arm64StackAdjust(s.frameSize, false) }\n\t\t\telse { s.out = Replace(s.out, frameEpilogue, arm64StackAdjust(s.frameSize, false)) }")
old="\t\tif s.optimiseMachine { s.out = arm64ForwardFunctionStackValues(s.out, s.frameSize, instructionInfo) }"
raise 'forward input' unless s.include?(old)
s=s.sub(old,"\t\tif s.optimiseMachine { s.out = Replace(s.out, arm64FrameExitMarker, frameEpilogue) }\n"+old)
File.write(p,s)
p=File.expand_path('../../worktrees/arm64-frame-exits/mehc/arm64_machine_policy.meh',__dir__)
s=File.read(p)
s=s.sub('@dot os',"@dot os\n\n// Resolve compiler-owned exits once, after allocation and frame compaction.\nconst arm64FrameExitMarker:string = \"// meh local frame exit\\n\"")
File.write(p,s)
