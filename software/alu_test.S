# ALU test: shifts, unsigned compares, and the I-type ALU forms.
# Each result goes to its own register; Unicorn checks them all.
# Cases come in pairs (srl/sra, slt/sltu, srli/srai) so one mismatch
# points at one property.
    .section .text
    .globl _start
_start:
    addi x1, x0, -16        # 0xFFFFFFF0: sign bit set
    addi x2, x0, 4          # small positive
    addi x3, x0, 33         # shift amount > 31: only low 5 bits count
    nop                     # keep forwarding out of this test
    nop
    nop

    sll   x10, x2, x2       # 0x00000040
    sll   x11, x1, x3       # 0xFFFFFFE0  (33 -> shift by 1)
    srl   x12, x1, x2       # 0x0FFFFFFF  (zero fill)
    sra   x13, x1, x2       # 0xFFFFFFFF  (sign fill)
    slt   x14, x1, x2       # 1  (-16 < 4 signed)
    sltu  x15, x1, x2       # 0  (0xFFFFFFF0 > 4 unsigned)
    sltu  x16, x2, x1       # 1
    sll   x17, x1, x0       # 0xFFFFFFF0  (shift by 0)

    slli  x18, x2, 29       # 0x80000000
    srli  x19, x1, 28       # 0x0000000F
    srai  x20, x1, 28       # 0xFFFFFFFF  (fails if decoded as srli)
    srli  x21, x1, 31       # 0x00000001  (largest shift)

    sltiu x22, x2, -1       # 1  (imm sign-extended to 0xFFFFFFFF, unsigned)
    sltiu x23, x1, 5        # 0
    slti  x24, x1, 5        # 1
    xori  x25, x1, -1       # 0x0000000F
    ori   x26, x2, 0x0F0    # 0x000000F4
    andi  x27, x1, 0x0FF    # 0x000000F0

loop:
    jal  x0, loop
    nop
    nop
