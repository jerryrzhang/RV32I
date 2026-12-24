# Branch test: all six branches, taken and not taken, plus a backward loop.
# Taken:     the 2 instructions after the branch must be skipped/flushed,
#            so each writes its own register (stays 0 if correct).
# Not taken: the instruction after the branch must run (sets its register).
    .section .text
    .globl _start
_start:
    addi x1, x0, -16        # 0xFFFFFFF0: negative signed, huge unsigned
    addi x2, x0, 4
    addi x3, x0, 4          # equal to x2
    nop
    nop
    nop

    # ---- expected TAKEN: x4..x19 must stay 0 ----
    beq  x2, x3, t1         # 4 == 4
    addi x4, x0, 1
    addi x5, x0, 1
t1: bne  x1, x2, t2         # -16 != 4
    addi x6, x0, 1
    addi x7, x0, 1
t2: blt  x1, x2, t3         # -16 < 4 signed
    addi x8, x0, 1
    addi x9, x0, 1
t3: bge  x2, x1, t4         # 4 >= -16 signed
    addi x10, x0, 1
    addi x11, x0, 1
t4: bge  x2, x3, t5         # 4 >= 4 (equal counts)
    addi x12, x0, 1
    addi x13, x0, 1
t5: bltu x2, x1, t6         # 4 < 0xFFFFFFF0 unsigned
    addi x14, x0, 1
    addi x15, x0, 1
t6: bgeu x1, x2, t7         # 0xFFFFFFF0 >= 4 unsigned
    addi x16, x0, 1
    addi x17, x0, 1
t7: bgeu x2, x3, t8         # 4 >= 4 unsigned (equal counts)
    addi x18, x0, 1
    addi x19, x0, 1
t8:

    # ---- expected NOT TAKEN: x20..x26 must become 1 ----
    beq  x1, x2, n1         # -16 != 4
    addi x20, x0, 1
n1: bne  x2, x3, n2         # 4 == 4
    addi x21, x0, 1
n2: blt  x2, x1, n3         # 4 < -16 is false (signed)
    addi x22, x0, 1
n3: bge  x1, x2, n4         # -16 >= 4 is false (signed)
    addi x23, x0, 1
n4: bltu x1, x2, n5         # 0xFFFFFFF0 < 4 is false (unsigned)
    addi x24, x0, 1
n5: bgeu x2, x1, n6         # 4 >= 0xFFFFFFF0 is false (unsigned)
    addi x25, x0, 1
n6: blt  x2, x3, n7         # 4 < 4 is false (equal)
    addi x26, x0, 1
n7:

    # ---- backward branch (negative offset), taken twice ----
    addi x30, x0, 3         # loop counter
back:
    addi x31, x31, 5        # x31 = 15 after 3 passes
    addi x30, x30, -1       # x30 = 0 at the end
    bne  x30, x0, back      # depends on the instruction right before it

loop:
    jal  x0, loop
    nop
    nop
