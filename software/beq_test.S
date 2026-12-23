    .section .text
    .globl _start
_start:
    addi x1, x0, 0x7
    addi x2, x0, 0x3
    beq  x1, x2, dont
    addi x3, x0, 0x5
    addi x4, x0, 0x5
    beq x3, x4, skip
    addi x6, x0, 0x1
    addi x7, x0, 0x1
    nop
    nop
    addi x5, x0, 0x10
loop:
    jal x0, loop
dont:
    addi x10, x0, 0x2
    jal x0, loop

skip:
    addi x5, x0, 0x10
    jal x0, loop
