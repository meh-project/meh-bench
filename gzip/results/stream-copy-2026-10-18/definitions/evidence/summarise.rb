ARGV.each do |path|
 s=File.read(path)
 puts path
 if s.include?('Total number in stack')
  puts s.split('Total number in stack').last.split('Binary Images:').first
 else
  puts s.lines.grep(/huffman|emitMatch|readInto|inflateCodes|memcpy|crc32/).first(45)
 end
end
