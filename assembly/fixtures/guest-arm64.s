.text
.globl _start
_start:
	bl bench_probe
	cmp x0, #30
	b.ne failed
	adr x1, result
	mov x0, #1
	mov x2, #5
	mov x8, #64
	svc #0
	mov x0, #0
	mov x8, #93
	svc #0
failed:
	mov x0, #1
	mov x8, #93
	svc #0
result:
	.ascii "4242\n"
