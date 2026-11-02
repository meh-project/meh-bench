# Run from SOURCE. EVIDENCE is SOURCE/.bench-work/coro-call-contract.
MEH_ARM64_CODE_BUILD_TIMEOUT=600 MEH_CACHE_DIR="$PWD/.bench-work/coro-call-contract/test-cache" bash tests/toolchain/arm64_code_test.sh "$PWD/.bench-work/coro-native-recovery/cfg-all-fixpoint/third" "$PWD/stdlib"
bash tests/toolchain/arm64_call_contract_test.sh "$PWD/.bench-work/coro-native-recovery/cfg-all-fixpoint/third" "$PWD/stdlib"
bash .bench-work/coro-call-contract/fixpoint.sh
bash .bench-work/coro-call-contract/build.sh
# Initial driver passed native arena/migration/roots/select/owner cancellation,
# then attempted to execute a test-only archive. The corrected driver resumes
# without repeating the completed native checks.
bash .bench-work/coro-call-contract/verify-initial.sh
SKIP_NATIVE_DONE=1 bash .bench-work/coro-call-contract/verify.sh
bash .bench-work/coro-call-contract/timing.sh
# sample was blocked by the sandbox; the identical profile script then ran
# with approved process-inspection access. Retain the blocked attempt.
bash .bench-work/coro-call-contract/profile.sh
PROFILE_FIRST=6 PROFILE_LAST=6 bash .bench-work/coro-call-contract/profile.sh
