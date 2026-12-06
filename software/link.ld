/* link.ld: memory layout for the single-cycle RV32I core.
 *
 * The core has separate instruction and data memories (Harvard), so code and
 * data are linked into separate address ranges and exported as separate .mem
 * files. The linker errors out if a program outgrows either memory.
 */

OUTPUT_ARCH("riscv")
ENTRY(_start)

MEMORY
{
    IMEM (rx) : ORIGIN = 0x00000000, LENGTH = 256   /* 64 words; PC resets to 0 */
    DMEM (rw) : ORIGIN = 0x00001000, LENGTH = 256   /* 64 words */
}

SECTIONS
{
    /* Startup code first, so _start lands at address 0. */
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
