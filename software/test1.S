    .section .text
    .globl _start
_start:
    addi x1, x0, 7
    addi x4, x0, 8
    sub x3, x1, x4
loop:
    jal x0, loop
