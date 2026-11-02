require 'rexml/parsers/pullparser'
require 'csv'
require 'fileutils'

# Keep only reusable frame/stack/value definitions, rather than an XML DOM.
class ProfileReader
	REUSABLE = %w[process pid binary frame tagged-backtrace thread-state weight].freeze
	attr_reader :total, :samples, :missing, :inclusive, :leaves, :chains
	def initialize(path, process, pid)
		@path, @process, @pid = path, process, pid
		@ids, @inclusive, @leaves, @chains = {}, Hash.new(0), Hash.new(0), Hash.new(0)
		@total = @samples = @missing = @tables = 0
	end
	def key(frame)
		binary = frame[2].find { |child| child[0] == 'binary' }
		[binary ? binary[1].fetch('name') : '<unknown>', frame[1].fetch('name')]
	end
	def row(parts)
		raise 'unexpected row schema' unless parts.map(&:first)[0..5] == %w[sample-time thread process core thread-state weight] && parts.size == 7
		process = parts[2]
		pid = process[2].find { |child| child[0] == 'pid' }
		raise 'missing process pid' unless pid
		return unless Integer(pid[3]) == @pid
		raise 'unexpected process name' unless process[1].fetch('fmt') == "#{@process} (#{@pid})"
		return unless parts[4][3] == 'Running'
		weight = Integer(parts[5][3])
		raise 'invalid weight' unless weight > 0
		@total += weight
		@samples += 1
		backtrace = parts[6]
		if backtrace == ['sentinel', {}, [], '']
			@missing += weight
			return
		end
		raise 'unexpected backtrace' unless backtrace[0] == 'tagged-backtrace' && !backtrace[2].empty? && backtrace[2].all? { |child| child[0] == 'frame' }
		frames = backtrace[2].map { |frame| key(frame) }
		@leaves[frames.first] += weight
		frames.uniq.each { |frame| @inclusive[frame] += weight }
		%w[hot_a hot_b].each do |hot|
			if frames.any? { |frame| frame[1] == hot }
				raise 'missing hot caller' unless frames.any? { |frame| frame[1] == hot.sub('hot', 'chain') }
				@chains[hot] += 1
			end
		end
	end
	def run
		stack = []
		File.open(@path) do |file|
			parser = REXML::Parsers::PullParser.new(file)
			while parser.has_next?
				event = parser.pull
				case event.event_type
				when :start_element
					name, attrs = event[0], event[1]
					@tables += 1 if name == 'schema' && attrs['name'] == 'time-profile'
					stack << [name, attrs, [], +'']
				when :text
					stack.last[3] << event[0] unless stack.empty?
				when :end_element
					node = stack.pop
					raise 'malformed nesting' unless node && node[0] == event[0]
					if node[1]['ref'] && REUSABLE.include?(node[0])
						original = @ids.fetch(node[1]['ref']) { raise 'unresolved reference' }
						raise 'reference type mismatch' unless original[0] == node[0]
						node = original
					elsif node[1]['id'] && REUSABLE.include?(node[0])
						raise 'duplicate definition' if @ids.key?(node[1]['id'])
						@ids[node[1]['id']] = node
					end
					if node[0] == 'row'
						row(node[2])
					elsif !stack.empty? && (REUSABLE.include?(node[0]) || %w[row thread sample-time core sentinel].include?(node[0]))
						stack.last[2] << node
					end
				end
			end
		end
		raise 'missing or ambiguous time-profile table' unless @tables == 1
		raise 'missing root samples' unless @samples > 0 && @total > 0
		raise 'unclosed document' unless stack.empty?
		self
	end
	def write(directory)
		FileUtils.mkdir_p(directory)
		{'self'=>@leaves, 'inclusive'=>@inclusive}.each do |name, values|
			CSV.open(directory + '/top-' + name + '.tsv', 'w', col_sep: "\t") do |csv|
				csv << %w[image function weight_ns percentage]
				values.sort_by { |key, weight| [-weight, key] }.each { |key, weight| csv << [*key, weight, 100.0 * weight / @total] }
			end
		end
		File.write(directory + '/coverage.tsv', "metric\tvalue\nsamples\t#{@samples}\nweight_ns\t#{@total}\nunavailable_weight_ns\t#{@missing}\n")
	end
end

if $PROGRAM_NAME == __FILE__
	raise 'usage: read-profile.rb XML PROCESS PID OUTPUT' unless ARGV.size == 4
	ProfileReader.new(ARGV[0], ARGV[1], Integer(ARGV[2])).run.write(ARGV[3])
end
