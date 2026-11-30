.text
.globl start
start:
.seh_proc start
	subq $40, %rsp
	.seh_stackalloc 40
	.seh_endprologue
	callq bench_probe
	callq *__imp_bench_export(%rip)
	addq $40, %rsp
	retq
.seh_endproc
