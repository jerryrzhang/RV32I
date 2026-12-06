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

SRCS := $(wildcard $(SW)/*.S)
MEMS := $(patsubst $(SW)/%.S,$(SWOUT)/%.mem,$(SRCS))
DUMPS := $(patsubst $(SW)/%.S,$(SWOUT)/%.dump,$(SRCS))

.PHONY: all lint test bit clean compile
.PRECIOUS: $(SWOUT)/%.elf $(SWOUT)/%.bin

all: bit

lint:
	verilator --lint-only -Wall -Irtl --top-module $(TOP) $(RTL)

test: compile_bulk
	cd tb && uv run pytest

bit: $(IMPL)/$(TOP).bit

# Rebuilt only when a source, constraint, memory file or the script changes.
$(IMPL)/$(TOP).bit: $(RTL) $(XDC) $(MEM) $(SCRIPT)
	mkdir -p $(BUILD) && cd $(BUILD) && $(VIVADO) -mode batch -notrace \
		-source ../$(SCRIPT) -tclargs $(PART) $(TOP) $(CURDIR)/$(IMPL)

compile_bulk: $(MEMS) $(DUMPS)

compile: $(SWOUT)/$(PROG).mem $(SWOUT)/$(PROG).dump

$(SWOUT)/%.elf: $(SW)/%.S $(SW)/link.ld
	mkdir -p $(SWOUT) && $(CROSS)gcc $(ARCH) -nostdlib -T $(SW)/link.ld -o $@ $<

$(SWOUT)/%.dump: $(SWOUT)/%.elf
	$(CROSS)objdump -d $< 

$(SWOUT)/%.bin: $(SWOUT)/%.elf
	$(CROSS)objcopy -O binary -j .text $< $@ 

$(SWOUT)/%.mem: $(SWOUT)/%.bin
	hexdump -v -e '1/4 "%08x\n"' $< > $@

clean:
	rm -rf $(BUILD)
