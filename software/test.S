    .section .text
    .globl _start
_start:
    addi x1, x0, 7
    addi x2, x0, 3
    sub x3, x1, x2
loop:
    jal x0, loop
