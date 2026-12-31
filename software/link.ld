/* link.ld: memory layout for the RV32I core.
 *
 * The core has separate instruction and data memories (Harvard), so code and
 * data are linked into separate address ranges and exported as separate .mem
 * files (imem.mem from .text, dmem.mem from .data). The linker errors out if
 * a program outgrows either memory.
 *
 * Sizes must match the RTL:
 *   IMEM  1024 words, indexed by pc[11:2]
 *   DMEM  1024 words, indexed by addr[11:2]
 * DMEM starts at 0x1000, a multiple of its size, so addr[11:2] is also the
 * word offset into DMEM (0x1000 -> word 0). The core does not decode the
 * upper address bits, so DMEM aliases every 4 KB; fine until MMIO needs a
 * real address decoder.
 */

OUTPUT_ARCH("riscv")
ENTRY(_start)

MEMORY
{
    IMEM (rx) : ORIGIN = 0x00000000, LENGTH = 4K   /* 1024 words; PC resets to 0 */
    DMEM (rw) : ORIGIN = 0x00001000, LENGTH = 4K   /* 1024 words */
}

SECTIONS
{
    /* Startup code first, so _start lands at address 0. riscv-tests puts its
     * entry point in .text.init (see software/env/riscv_test.h). */
    .text : {
        *(.text.init)
        *(.text*)
    } > IMEM

    /* Everything the program reads or writes as data. Read-only data lives
     * here too: the core cannot load from instruction memory. */
    .data : {
        *(.rodata*)
        *(.data*)
        *(.sdata*)
        *(.bss*)
        *(.sbss*)
    } > DMEM
}
