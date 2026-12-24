# LUI / AUIPC test. Each result goes to its own register; Unicorn checks them.
    .section .text
    .globl _start
_start:
    lui   x1, 0x80000       # 0x80000000  top bit set: no sign-extension surprises
    lui   x2, 0x12345       # 0x12345000
    lui   x3, 0xFFFFF       # 0xFFFFF000  all upper bits set
    lui   x0, 0x12345       # x0 must stay 0

    # Full 32-bit constant. The low part is -1, so %hi rounds up to 0x12346.
    lui   x4, %hi(0x12345FFF)
    addi  x4, x4, %lo(0x12345FFF)   # 0x12345FFF (uses forwarding from the lui)

    # AUIPC: result uses the PC of the AUIPC itself, so each one differs.
    auipc x5, 0             # PC of this instruction
    auipc x6, 0             # 4 more than x5
    auipc x7, 1             # its PC + 0x1000
    auipc x8, 0x80000       # its PC + 0x80000000
    nop
    auipc x9, 0xFFFFF       # its PC - 0x1000 (wraps around)

loop:
    jal   x0, loop
    nop
    nop
