.text
.macro STEP dst, val
	addq $\val, \dst
.endm
.macro STEPS dst
	.irp step, 1, 2, 4
		STEP \dst, \step
	.endr
.endm

.globl BENCH_PROBE
BENCH_PROBE:
UNWIND_START
LOC_FIRST
	/* Nested expansion must preserve the source location. */
#if defined(VALUE) && VALUE > 0
	movl $VALUE, %eax
#else
	movl $11, %eax
#endif
	STEPS %rax
LOC_LAST
UNWIND_END
	retq
UNWIND_FINISH

.globl BENCH_PROBE_END
BENCH_PROBE_END:
.p2align 5, 0
.globl BENCH_ENCODINGS
BENCH_ENCODINGS:
	movq 16(%rax,%rcx,8), %rdx
	cmoveq %rdx, %rax
	pxor %xmm1, %xmm0
	aesenc %xmm1, %xmm0
	lock xaddq %rax, (%rdx)
	addsd %xmm1, %xmm0
	retq

.data
.p2align 3
.globl BENCH_POINTER
BENCH_POINTER:
	.quad BENCH_PROBE
