# Load-use hazard test (Harris & Harris sequence), compared against Unicorn.
    .section .text
    .globl _start
_start:
    addi s5, x0, 0x400      # base address (clear of code in Unicorn)
    addi s4, x0, 0x6C       # value to store
    addi t3, x0, 0x0F
    addi s6, x0, 0x30
    addi s2, x0, 5
    addi s7, x0, 0x7FF      # old s7: must differ from the loaded value
    nop
    nop
    nop
    sw   s4, 40(s5)         # mem[0x428] = 0x6C
    nop
    nop
    nop

    lw   s7, 40(s5)         # s7 = 0x6C
    and  s8, s7, t3         # s8 = 0x0C  (needs stall + forward)
    or   t2, s6, s7         # t2 = 0x7C  (needs forward from WB)
    sub  s3, s7, s2         # s3 = 0x67  (no hazard)

loop:
    jal  x0, loop
    nop
    nop
