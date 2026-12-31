// riscv_test.h: minimal test environment for riscv-tests (rv32ui) on this core.
//
// Replaces riscv-tests' env/p/riscv_test.h, which needs CSRs, trap handlers
// and a tohost/fromhost interface. This core has none of those, so a test
// simply ends with ECALL and reports its result in gp (x3):
//   gp == 1                 pass
//   gp == (n << 1) | 1      test case n failed
// The testbench stops when the ECALL reaches writeback, then checks gp.

#ifndef _ENV_MINIMAL_RISCV_TEST_H
#define _ENV_MINIMAL_RISCV_TEST_H

// Register holding the current test case number. test_macros.h writes it
// before each case ("li TESTNUM, n").
#define TESTNUM gp

// ISA selection. The standard env uses these to set up machine state;
// nothing needs setting up here. rv32ui/*.S redefines RVTEST_RV64U as
// RVTEST_RV32U before including the rv64ui test body.
#define RVTEST_RV32U
#define RVTEST_RV64U

// Program entry. link.ld puts .text.init first, so _start is at address 0,
// where the PC resets.
#define RVTEST_CODE_BEGIN       \
        .section .text.init;    \
        .align  2;              \
        .globl  _start;         \
_start:

// Backstop: only reached if the core fails to halt on the ECALL above it.
#define RVTEST_CODE_END         \
1:      j 1b;

// Pass: gp = 1. a7/a0 follow the usual exit-syscall convention
// (93 = exit, a0 = exit code) so other simulators read the result too.
#define RVTEST_PASS             \
        fence;                  \
        li  TESTNUM, 1;         \
        li  a7, 93;             \
        li  a0, 0;              \
        ecall

// Fail: gp = (n << 1) | 1, so the low bit marks failure and gp >> 1 is the
// failing case. If gp is 0 (failed before any case started), spin forever;
// the testbench timeout catches it.
#define RVTEST_FAIL             \
        fence;                  \
1:      beqz TESTNUM, 1b;       \
        sll  TESTNUM, TESTNUM, 1; \
        or   TESTNUM, TESTNUM, 1; \
        li   a7, 93;            \
        addi a0, TESTNUM, 0;    \
        ecall

// Data section markers. Tests put their tables (tdat:) between these.
#define RVTEST_DATA_BEGIN       \
        .align 4;

#define RVTEST_DATA_END         \
        .align 4;

#endif
