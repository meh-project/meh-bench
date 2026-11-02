require 'fileutils'
root=ARGV.fetch(0)
out=ARGV.fetch(1)
files=%w[bench/darwin-arm64/runner/checks/03_ownership_strings.sh bench/darwin-arm64/runner/checks/06_maps_floats.sh]
files.each do |relative|
 source=File.read(root+'/'+relative)
 if relative.include?('03_ownership')
  first=source.index('check_marked_output() {')
  last=source.index("\ncheck_ownership_builtins()",first)
  raise 'marked helper boundaries missing' unless first && last
  helper=source[first...last]
  raise 'expected flags declaration missing' unless helper.include?('local -a build_flags=(--force)')
  helper.sub!('local -a build_flags=(--force)', 'local -a build_flags=(--force) backend_flags=(--force)')
  target="\tfor backend in darwin-arm64 llvm; do\n"
  raise 'expected loop missing' unless helper.include?(target)
  helper.sub!(target, target+"\t\tbackend_flags=(\"${build_flags[@]}\")\n\t\tif [[ \"$backend\" == darwin-arm64 && \"${MEH_TEST_VERBOSE_DIRECT:-no}\" == yes ]]; then backend_flags+=(-v); fi\n")
  helper.gsub!('printf \'%q \' "${build_flags[@]}"','printf \'%q \' "${backend_flags[@]}"')
  helper.gsub!('"$fixture" "${build_flags[@]}" -o', '"$fixture" "${backend_flags[@]}" -o')
  source[first...last]=helper
 else
  before=<<'TEXT'
check_constant_branches() {
	check_string_memory constant_branches "$DIR/constant_branches/main.meh" no
	check_verbose_direct "$DIR/constant_branches/main.meh" 0 constant-branches 60
}
TEXT
  after=<<'TEXT'
check_constant_branches() {
	# Reuse the semantic build for the verbose pipeline assertion.
	MEH_TEST_VERBOSE_DIRECT=yes check_string_memory constant_branches "$DIR/constant_branches/main.meh" no
	if ! verbose_direct_programme_tools "$TMP/constant_branches/darwin-arm64.log"; then
		cat "$TMP/constant_branches/darwin-arm64.log" >&2
		printf 'error: direct constant-branches programme must use llvm-mc; opt/llc are allowed only within completed static-runtime builds\n' >&2
		return 1
	fi
	printf 'backend check: verbose direct constant-branches programme uses llvm-mc; static-runtime commands checked separately\n'
}
TEXT
  raise 'constant branch helper differs' unless source.include?(before)
  source.sub!(before,after)
 end
 target=out+'/'+relative
 FileUtils.mkdir_p(File.dirname(target))
 File.write(target,source)
end
