# Inspect avoidable string copies before another small scanner trial

Use the accepted declared-name compiler and fresh profile as the predecessor.
Do not promote the scanner snapshot or repeat its screen unchanged. CPU self
samples assign 6.41% to string concatenation, with a further 2.15% directly under
raw allocation from concatenation. Inclusive samples directly below
`arm64EmitStatementSequence` account for 1.85%, and below `io.ReadAmount` for
1.25%. These overlap other profile totals and are leads, not predicted savings.

ARM64 already has private string accumulators in `arm64_string_accumulators.meh`.
Its use classifier permits only a single-result direct return of the accumulator.
`io.ReadAmount` returns its private string together with an error, so that exact
use falls back to ordinary concatenation. Audit this exclusion and generated
code first. A bounded extension could allow a direct accumulator name in exactly
one result of a multiple-result return while checking all other operands with
the existing rules. Prove append operands cannot expose or mutate the accumulator;
preserve shadowing, defer, statement-binding and uncertain-use fallbacks. Do not
turn this into general ownership-effect summaries or an ABI change.

A separate existing LLVM technique appends later operands to an already fresh
concatenation temporary. Check direct binary-string lowering around
`arm64_backend.meh:3809` against LLVM `irgen_expr.meh` before implementing anything.
Consuming a provably fresh temporary may avoid repeated whole-prefix copies;
retain left-to-right evaluation, alias/lifetime safety, cleanup and conservative
fallbacks. Do not assume arbitrary local or field strings are private.

Choose one independently bounded experiment after the audit. Reuse existing
string and IO families, adding only missing multiple-return, alias, shadowing,
error-partial-result or evaluation-order cases. Check emitted calls and semantic
parity before timing. Start with three alternating full-compiler pairs, keeping
cold separate; extend promising results to seven and investigate regressions
with fifteen. Only justified candidates proceed to broad existing acceptance,
separate resources and three-generation static self-host. Bump the direct cache
revision if generated output changes. Stop repeated unexplained failures.

Future amd64 can reuse proven temporary ownership and accumulator classification
while retaining its own call/return ABI. Allocation operation telemetry still
needs availability and calibration checks before it can quantify savings;
process RSS, footprint and static frames are not heap measurements.
