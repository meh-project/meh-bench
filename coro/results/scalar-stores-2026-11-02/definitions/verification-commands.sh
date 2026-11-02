# Run from the checkout. Each build wrapper bounds compilation at 600 seconds;
# tests retain their own 60-second execution bounds.
MEH_ARM64_CODE_BUILD_TIMEOUT=600 MEH_CACHE_DIR="$PWD/.bench-work/coro-scalar-stores/test-cache" bash tests/toolchain/arm64_code_test.sh "$PWD/.bench-work/coro-call-contract/fixpoint/third" "$PWD/stdlib"
bash .bench-work/coro-scalar-stores/fixpoint.sh
bash .bench-work/coro-scalar-stores/verify.sh
bash .bench-work/coro-scalar-stores/build.sh
bash .bench-work/coro-scalar-stores/inspect.sh
ruby .bench-work/coro-scalar-stores/focused.rb .bench-work/coro-scalar-stores
ruby .bench-work/coro-scalar-stores/provider-inspect.rb .bench-work/coro-scalar-stores
ruby .bench-work/coro-scalar-stores/prepare-evidence.rb
bash .bench-work/coro-scalar-stores/timing.sh
# Run profile.sh separately with approved process-inspection access if sandboxed.
bash .bench-work/coro-scalar-stores/profile-finish.sh
PROFILE_FIRST=6 PROFILE_LAST=6 bash .bench-work/coro-scalar-stores/profile-finish.sh
ruby .bench-work/coro-scalar-stores/regression-comparison.rb .bench-work/coro-scalar-stores
ruby .bench-work/coro-scalar-stores/archive.rb
