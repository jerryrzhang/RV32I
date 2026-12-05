# Usage: make lint | make test | make bit | make clean
# Project settings live here; scripts/build.tcl receives them as arguments.

VIVADO := /opt/Xilinx/2026.1/Vivado/bin/vivado
PART   := xc7a35tcpg236-1
TOP    := Top_Module
BUILD  := build
IMPL   := $(BUILD)/impl

RTL    := $(wildcard rtl/*.v rtl/*.sv)
XDC    := $(wildcard constraints/*.xdc)
MEM    := $(wildcard mem/*.mem)
SCRIPT := scripts/build.tcl

.PHONY: all lint test bit clean

all: bit

lint:
	verilator --lint-only -Wall -Irtl --top-module $(TOP) $(RTL)

test:
	cd tb && uv run pytest

bit: $(IMPL)/$(TOP).bit

# Rebuilt only when a source, constraint, memory file or the script changes.
$(IMPL)/$(TOP).bit: $(RTL) $(XDC) $(MEM) $(SCRIPT)
	mkdir -p $(BUILD) && cd $(BUILD) && $(VIVADO) -mode batch -notrace \
		-source ../$(SCRIPT) -tclargs $(PART) $(TOP) $(CURDIR)/$(IMPL)

clean:
	rm -rf $(BUILD)
