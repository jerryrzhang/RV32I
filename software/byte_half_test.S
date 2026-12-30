# Byte/halfword loads and stores (LB LH LBU LHU SB SH), compared against Unicorn.
# Source word 0x80FF7F01, byte lanes (lane3..lane0) = 80 FF 7F 01
    .section .text
    .globl _start
_start:
    addi s0, x0, 0x400       # base address
    lui  t0, 0x80FF8
    addi t0, t0, -255        # t0 = 0x80FF7F01
    lui  t1, 0x12345
    addi t1, t1, 0x6AB       # t1 = 0x123456AB (low byte AB, low half 56AB)
    sw   t0, 0(s0)           # 0x400: load source
    sw   t0, 4(s0)           # 0x404: SB target
    sw   t0, 8(s0)           # 0x408: SB target
    sw   t0, 12(s0)          # 0x40C: SH target
    sw   t0, 16(s0)          # 0x410: SH target

# --- loads: every lane, signed and unsigned ---
    lb   a0, 0(s0)           # 00000001
    lb   a1, 1(s0)           # 0000007F
    lb   a2, 2(s0)           # FFFFFFFF
    lb   a3, 3(s0)           # FFFFFF80
    lbu  a4, 1(s0)           # 0000007F
    lbu  a5, 2(s0)           # 000000FF
    lbu  a6, 3(s0)           # 00000080
    lh   a7, 0(s0)           # 00007F01
    lh   s2, 2(s0)           # FFFF80FF
    lhu  s3, 0(s0)           # 00007F01
    lhu  s4, 2(s0)           # 000080FF

# --- stores: each followed straight away by a load of the same word ---
    sb   t1, 4(s0)           # 0x404 lane 0
    sb   t1, 6(s0)           # 0x404 lane 2
    lw   s5, 4(s0)           # 80AB7FAB
    sb   t1, 9(s0)           # 0x408 lane 1
    sb   t1, 11(s0)          # 0x408 lane 3
    lw   s6, 8(s0)           # ABFFAB01
    sh   t1, 12(s0)          # 0x40C low half
    lw   s7, 12(s0)          # 80FF56AB
    sh   t1, 18(s0)          # 0x410 high half
    lw   s8, 16(s0)          # 56AB7F01

# --- sub-word load of sub-word-stored data ---
    lb   s9, 6(s0)           # FFFFFFAB
    lhu  s10, 18(s0)         # 000056AB

# --- store data forwarded from the previous instruction ---
    addi t2, x0, 0x5C
    sb   t2, 13(s0)          # 0x40C lane 1
    lw   s11, 12(s0)         # 80FF5CAB

# --- load-use: the extended value must be what gets forwarded ---
    lb   t3, 3(s0)           # FFFFFF80
    addi t4, t3, 1           # FFFFFF81
    lhu  t5, 2(s0)           # 000080FF
    add  t6, t5, t5          # 000101FE

loop:
    jal  x0, loop
    nop
    nop
