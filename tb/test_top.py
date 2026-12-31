import os
import shutil
import pytest
from pathlib import Path

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ClockCycles, FallingEdge
from cocotb_tools.runner import get_runner

from unicorn import Uc, UC_ARCH_RISCV, UC_MODE_RISCV32, UC_HOOK_INTR
from unicorn.riscv_const import UC_RISCV_REG_X0


ROOT = Path(__file__).resolve().parent.parent
TOP = "Top_Module"
PROG = "test"
BUILD_DIR = ROOT / "build" / "sim" / TOP
CLK_PERIOD_NS = 10

SW_OUT = ROOT / "build" / "sw"        # own programs, built by make compile_bulk
RV_OUT = ROOT / "build" / "rv32ui"    # riscv-tests, built by make rv32ui
DMEM_BASE = 0x1000                    # must match DMEM in software/link.ld

PROGRAMS = sorted(p.stem for p in (ROOT / 'software').glob("*.S"))
# The Makefile decides which rv32ui tests exist (and which are skipped), so
# take whatever it built. ".imem.mem" -> strip twice to get the bare name.
RV32UI = sorted(Path(p.stem).stem for p in RV_OUT.glob("*.imem.mem"))

def on_intr(uc, intno, user_data):
    uc.emu_stop()


async def reset(dut, cycles=2):
    Clock(dut.clk, CLK_PERIOD_NS, unit="ns").start()
    dut.rst.value = 1
    await ClockCycles(dut.clk, cycles)
    dut.rst.value = 0


async def trace(dut, cycles):
    # run n cycles and log trace each time
    
    dp = dut.dp
    for _ in range(cycles):
        await FallingEdge(dut.clk)
        instr = dp.instrF.value.to_unsigned()
        rd = (instr >> 7) & 0x1F  # rd field, instr[11:7]
        dut._log.info(
            f"pc={dp.pc.value.to_unsigned():08x} "
            f"instr={instr:08x} "
            f"RegWrite={dut.RegWrite.value} ALUSrc={dut.ALUSrc.value} "
            f"ResultSrc={dut.ResultSrc.value} "
            f"alu={dp.alu_result.value.to_unsigned():08x} "
            f"wb=x{rd}<-{dp.rfWrite.value.to_unsigned():08x}"
            f"{dut.dp.rfile.registers[0].value.to_unsigned()}, {dut.dp.rfile.registers[1].value.to_unsigned()}, {dut.dp.rfile.registers[2].value.to_unsigned()}, {dut.dp.rfile.registers[3].value.to_unsigned()}"
        )

async def run(dut, cycles):
    i = 0
    loop = True

    while loop and i < cycles:
        await FallingEdge(dut.clk)
        if dut.dp.haltW.value == 1:
            loop = False
        i += 1

    return not loop
    

# cocotb test names must not start with "test_", or pytest will try to run them too.
@cocotb.test()
async def load_instruction(dut):
    await reset(dut)
    steps = 1000
    dut._log.info(dut.dp.imem.RAM[0])

    prog = os.environ["PROG"]
    test_dir = Path(os.environ["TEST_DIR"])

    mu = Uc(UC_ARCH_RISCV, UC_MODE_RISCV32)
    mu.mem_map(0x0, 0x2000)
    mu.mem_write(0x0, (test_dir / 'imem.bin').read_bytes())
    mu.mem_write(DMEM_BASE, (test_dir / 'dmem.bin').read_bytes())  # empty unless the program has .data

    mu.hook_add(UC_HOOK_INTR, on_intr)

    mu.emu_start(0x0, 0xFFFFFFFF, count = steps)

    ecall = await run(dut, steps)

    assert ecall == True

    mismatches = []
    for i in range(32):
        cpu = dut.dp.rfile.registers[i].value.to_unsigned()
        ref = mu.reg_read(UC_RISCV_REG_X0 + i)
        if cpu != ref:
            mismatches.append(f"x{i}: cpu={cpu:08x} ref={ref:08x}")

    assert not mismatches, f"{prog}: {len(mismatches)} register(s) differ\n" + "\n".join(mismatches)


# riscv-tests: self-checking. Each case puts its number in gp (x3) and jumps
# to fail on a wrong result. At the ECALL: gp == 1 pass, else gp >> 1 = case.
@cocotb.test()
async def rv32ui_check(dut):
    await reset(dut)
    name = os.environ["PROG"]
    max_cycles = 20000      # largest test (ld_st) is ~935 instructions + stalls

    halted = await run(dut, max_cycles)
    assert halted, f"{name}: no ECALL within {max_cycles} cycles"

    gp = dut.dp.rfile.registers[3].value.to_unsigned()
    assert gp == 1, (
        f"{name}: failed test case {gp >> 1} (gp={gp:#x}). "
        f"Look for 'TEST_...( {gp >> 1},' in third_party/riscv-tests/isa/rv64ui/{name}.S "
        f"and the code in build/rv32ui/{name}.dump"
    )


# ---------------------------------------------------------------------------
# pytest entry points: build the RTL with Verilator once, then run one cocotb
# test per program in its own directory (holding that program's .mem files).
# ---------------------------------------------------------------------------
WAVES = os.getenv("WAVES") == "1"


@pytest.fixture(scope="session")
def runner():
    # session scope: built once per pytest run, shared by every test below.
    r = get_runner("verilator")
    r.build(
        sources=sorted((ROOT / "rtl").glob("*.v")) + sorted((ROOT / "rtl").glob("*.sv")),
        hdl_toplevel=TOP,
        build_dir=BUILD_DIR,
        waves=WAVES,
        always=True,
    )
    return r


def run_program(runner, out_dir, name, testcase, kind):
    """Copy one program's memory images into its own test dir and simulate it.

    $readmemh in the RTL opens imem.mem / dmem.mem relative to the simulator's
    working directory, which is test_dir.
    """
    test_dir = BUILD_DIR / kind / name
    os.makedirs(test_dir, exist_ok=True)
    for src, dst in [("imem.mem", "imem.mem"), ("dmem.mem", "dmem.mem"),
                     ("imem.bin", "imem.bin"), ("dmem.bin", "dmem.bin")]:
        shutil.copy(out_dir / f"{name}.{src}", test_dir / dst)

    runner.test(
        hdl_toplevel=TOP,
        test_module=Path(__file__).stem,
        testcase=testcase,          # run only this cocotb test, not every one in the file
        waves=WAVES,
        test_dir=test_dir,
        extra_env={"PROG": name, "TEST_DIR": str(test_dir)},
    )


# Own programs: compared register-by-register against Unicorn.
@pytest.mark.parametrize('prog', PROGRAMS)
def test_program(runner, prog):
    run_program(runner, SW_OUT, prog, "load_instruction", "sw")


# riscv-tests rv32ui: pass/fail read from gp.
@pytest.mark.parametrize('name', RV32UI)
def test_rv32ui(runner, name):
    run_program(runner, RV_OUT, name, "rv32ui_check", "rv32ui")


# if __name__ == "__main__":
#     os.makedirs(BUILD_DIR)
#     shutil.copy(ROOT / 'build' / 'sw' / 'imem.mem', BUILD_DIR / 'imem.mem')
