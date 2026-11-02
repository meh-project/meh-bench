root=ARGV.fetch(0)
p="#{root}/mehc/arm64_machine_rewrite.meh";s=File.read(p)
s=s.sub("\tapplied:bool\n", "\tapplied:bool\n\tauditStores:string\n")
anchor="\tregisters = new(map[int64]arm64.Register)"
instrument=<<~'MEH'
	if packHomes
	{
		for block = f.blocks
		{
			live = block.liveOut
			for index = block.end - 1; index >= block.first; index -= 1
			{
				op = f.operations[index]; effect = op.instruction
				id, found = f.slots[effect.stackOffset]
				if effect.kind == Arm64MachineKind.Store and found and f.locals[id].reads > 0 and
					f.locals[id].colour == -1 and (live & op.definitions) == 0
				{
					r.auditStores += " index=" + index.str() + " slot=" + effect.stackOffset.str() + " source=" + effect.use
				}
				live = op.uses | (live & ~op.definitions)
			}
		}
	}
MEH
abort 'missing rewrite anchor' unless s.include?(anchor)
s=s.sub(anchor,instrument+anchor);File.write(p,s)
p="#{root}/mehc/arm64_machine_locals.meh";s=File.read(p)
anchor="\tif err != nil { ret allocation, err }"
s=s.sub(anchor,anchor+"\n\tif allocation.auditStores != \"\" { eprintln(\"STORE-AUDIT \" + s.currentFunction.text + allocation.auditStores) }\n")
File.write(p,s)
