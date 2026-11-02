require_relative 'read-profile'

class CallerReader < ProfileReader
	def initialize(*args)
		super
		@edges = Hash.new(0)
	end
	def row(parts)
		previous = samples
		super
		return if samples == previous || parts[6][0] != 'tagged-backtrace'
		frames = parts[6][2].map { |frame| key(frame) }
		targets = %w[mehfn.listRetain mehfn.listRelease mehfn.strings.indexOfSequence$string arm64RememberRuntimeInputs arm64SealRuntimeInputs cacheKey cacheHashField hashStrAppend writeCacheText mehfn.json.Marshal mehfn.json.jsonWriteString mehfn.json.jsonParseString mehfn.strConcat mehfn.strings.IndexOf mehfn.strings.copyStringBytes mehfn.strings.HasPrefix mehfn.strings.Contains arm64LocalUsedRegisters arm64ExprType arm64DeclaredType arm64AllocateDecodedLocalHomes arm64CollectionParametersBorrowed arm64StackFrameSize arm64LocalHomesSafe arm64ClassFieldOffset arm64TypeKey mehfn.syntax.StrHasPrefix arm64BorrowLocalListRead arm64StableListReadIndex arm64ForwardFunctionStackValues arm64ExprValue mehfn.mapIter mehfn.runtimeRawAlloc mehfn.alloc mehfn.create mehfn.release mehfn.retain arm64MachineRegisterIdentity arm64FunctionInstruction arm64ClassInfo arm64ClassField arm64FunctionFieldCallWithType arm64ClassFieldIndex arm64GlobalMemberKey mehfn.mapGet mehfn.mapSet mehfn.mapHash mehfn.mapNew mehfn.mapGrow mehfn.mapRetain mehfn.mapRelease mehfn.mapFree mehfn.strings.Join mehfn.strings.Replace arm64BuildDecodedLocalCFG arm64LocalLiveness arm64ColourLocals arm64LocalAllocationValid arm64BorrowLocalListStore arm64StableListStoreValue arm64FunctionFrameSize arm64AllocateFunctionLocals arm64MachineFrameEpilogue]
		frames.each_cons(2).select { |child, parent| targets.include?(child[1]) }.uniq.each do |child, parent|
			@edges[[*child, *parent]] += Integer(parts[5][3])
		end
	end
	def write(directory)
		super
		CSV.open(directory + '/callers.tsv', 'w', col_sep: "\t") do |csv|
			csv << %w[child_image child parent_image parent weight_ns percentage]
			@edges.sort_by { |key, weight| [-weight, key] }.each { |key, weight| csv << [*key, weight, 100.0 * weight / total] }
		end
	end
end

raise 'usage: callers.rb XML PROCESS PID OUTPUT' unless ARGV.size == 4
CallerReader.new(ARGV[0], ARGV[1], Integer(ARGV[2])).run.write(ARGV[3])
