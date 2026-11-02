# Four eight-million-byte inputs with periods 1, 3, 5 and 7.
# Patterns are A, ABC, ABCDE and ABCDEFG; truncate to exactly 8,000,000 bytes.
out = ARGV.fetch(0)
[1, 3, 5, 7].each do |n|
 pattern = (0...n).map { |i| (65 + i).chr }.join
 File.binwrite("#{out}/period#{n}.input", (pattern * ((8000000 + n - 1) / n))[0, 8000000])
end
