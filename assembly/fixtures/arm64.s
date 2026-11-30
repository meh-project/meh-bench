.text
.file 1 "fixture.s"
.macro STEP dst, val
	add \dst, \dst, #\val
.endm
.macro STEPS dst
	.irp step, 1, 2, 4
		STEP \dst, \step
	.endr
.endm

.globl BENCH_PROBE
BENCH_PROBE:
.cfi_startproc
.loc 1 17 0
	/* Nested expansion must preserve the source location. */
#if defined(VALUE) && VALUE > 0
	mov x0, #VALUE
#else
	mov x0, #11
#endif
	STEPS x0
.loc 1 26 0
	ret
.cfi_endproc

.globl BENCH_PROBE_END
BENCH_PROBE_END:
.p2align 5, 0
.globl BENCH_ENCODINGS
BENCH_ENCODINGS:
	ldr x0, [x1, x2, lsl #3]
	csel x0, x1, x2, eq
	add v0.4s, v1.4s, v2.4s
	aese v0.16b, v1.16b
	ldaxr x0, [x1]
	stlxr w3, x0, [x1]
	fadd d0, d1, d2
	ret

.data
.p2align 3
.globl BENCH_POINTER
BENCH_POINTER:
	.quad BENCH_PROBE
