# JALR test. After each jalr, the 2 wrong-path instructions write their own
# registers (must stay 0); the target sets a register to show it was reached.
# All targets come from `la` (auipc + addi) right before the jalr, so rs1 is
# always forwarded.
    .section .text
    .globl _start
_start:
    # 1. call and return through ra (the normal function-call pattern)
    jal  ra, func           # x1 = return address
    addi x10, x0, 1         # must run after the return

    # 2. positive offset, rd != x0 (link value checked)
    la   x6, tgt2 - 12
    jalr x7, 12(x6)         # x7 = address of the next instruction
    addi x11, x0, 1         # wrong path
    addi x12, x0, 1         # wrong path
tgt2:
    addi x13, x0, 1         # reached

    # 3. negative offset (imm bit 10 set: fails if decoded as sub)
    la   x8, tgt3 + 16
    jalr x0, -16(x8)
    addi x14, x0, 1         # wrong path
    addi x15, x0, 1         # wrong path
tgt3:
    addi x16, x0, 1         # reached

    # 4. target with bit 0 set: hardware must clear it
    la   x9, tgt4
    jalr x0, 1(x9)
    addi x17, x0, 1         # wrong path
    addi x18, x0, 1         # wrong path
tgt4:
    addi x19, x0, 1         # reached

loop:
    jal  x0, loop
    nop
    nop

func:
    addi x20, x0, 1         # function body ran
    jalr x0, 0(ra)          # ret
    addi x21, x0, 1         # wrong path
    addi x22, x0, 1         # wrong path
