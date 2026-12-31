#Usage: make lint | make test | make bit | make clean
# Project settings live here; scripts/build.tcl receives them as arguments.

VIVADO := /opt/Xilinx/2026.1/Vivado/bin/vivado
PART   := xc7a35tcpg236-1
TOP    := Top_Module
BUILD  := build
SW     := software
SWOUT  := $(BUILD)/sw
CROSS  := riscv-none-elf-
ARCH   := -march=rv32i -mabi=ilp32
IMPL   := $(BUILD)/impl

RTL    := $(wildcard rtl/*.v rtl/*.sv)
XDC    := $(wildcard constraints/*.xdc)
MEM    := $(wildcard mem/*.mem)
SCRIPT := scripts/build.tcl

# Our own test programs: software/*.S -> build/sw/
SRCS  := $(wildcard $(SW)/*.S)
PROGS := $(patsubst $(SW)/%.S,%,$(SRCS))

# riscv-tests rv32ui: third_party/riscv-tests/isa/rv32ui/*.S -> build/rv32ui/
# fence_i needs Zifencei (and writable imem); ma_data needs misaligned access.
RVTESTS  := third_party/riscv-tests/isa
RVSRC    := $(RVTESTS)/rv32ui
RVOUT    := $(BUILD)/rv32ui
RV_SKIP  := fence_i ma_data
RV_PROGS := $(filter-out $(RV_SKIP),$(patsubst $(RVSRC)/%.S,%,$(wildcard $(RVSRC)/*.S)))

# Every program produces imem.mem (.text) + dmem.mem (.data) + a disassembly.
outputs = $(foreach p,$(2),$(1)/$(p).imem.mem $(1)/$(p).dmem.mem $(1)/$(p).dump)
SW_OUTS := $(call outputs,$(SWOUT),$(PROGS))
RV_OUTS := $(call outputs,$(RVOUT),$(RV_PROGS))

.PHONY: all lint test bit clean compile compile_bulk rv32ui
# Keep intermediate files (.elf, .bin) instead of deleting them after a build.
.SECONDARY:

all: bit

lint:
	verilator --lint-only -Wall -Irtl --top-module $(TOP) $(RTL)

test: compile_bulk rv32ui
	cd tb && uv run pytest

bit: $(IMPL)/$(TOP).bit

# Rebuilt only when a source, constraint, memory file or the script changes.
$(IMPL)/$(TOP).bit: $(RTL) $(XDC) $(MEM) $(SCRIPT)
	mkdir -p $(BUILD) && cd $(BUILD) && $(VIVADO) -mode batch -notrace \
		-source ../$(SCRIPT) -tclargs $(PART) $(TOP) $(CURDIR)/$(IMPL)

compile_bulk: $(SW_OUTS)

rv32ui: $(RV_OUTS)

# One program: make compile PROG=alu_test
compile: $(call outputs,$(SWOUT),$(PROG))

# --- .S -> .elf (the only step that differs between the two sets) ---
$(SWOUT)/%.elf: $(SW)/%.S $(SW)/link.ld
	@mkdir -p $(@D)
	$(CROSS)gcc $(ARCH) -nostdlib -T $(SW)/link.ld -o $@ $<

# riscv-tests: our minimal env header replaces their env/p/riscv_test.h.
$(RVOUT)/%.elf: $(RVSRC)/%.S $(SW)/link.ld $(SW)/env/riscv_test.h
	@mkdir -p $(@D)
	$(CROSS)gcc $(ARCH) -nostdlib -T $(SW)/link.ld \
		-I$(SW)/env -I$(RVTESTS)/macros/scalar -o $@ $<

# --- shared by both: % can contain slashes, so these match build/sw/x and build/rv32ui/x ---
# Split the ELF into the two memories. Each section starts at byte 0 of its
# .bin, so the first word of .data (0x1000) becomes dmem word 0.
$(BUILD)/%.imem.bin: $(BUILD)/%.elf
	$(CROSS)objcopy -O binary -j .text $< $@

$(BUILD)/%.dmem.bin: $(BUILD)/%.elf
	$(CROSS)objcopy -O binary -j .data $< $@

# Binary -> one hex word per line for $readmemh. No .data gives an empty file.
$(BUILD)/%.mem: $(BUILD)/%.bin
	hexdump -v -e '1/4 "%08x\n"' $< > $@

# Disassembly with addresses, for looking up failing instructions/test cases.
$(BUILD)/%.dump: $(BUILD)/%.elf
	$(CROSS)objdump -d $< > $@

clean:
	rm -rf $(BUILD)
