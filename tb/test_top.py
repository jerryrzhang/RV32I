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

PROGRAMS = sorted(p.stem for p in (ROOT / 'software').glob("*.S"))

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

    c_bytes = (BUILD_DIR / prog / 'imem.bin').read_bytes()
    mu = Uc(UC_ARCH_RISCV, UC_MODE_RISCV32)
    mu.mem_map(0x0, 0x2000)
    mu.mem_write(0x0, c_bytes)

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

# pytest entry point: builds the RTL with Verilator, then runs the cocotb tests above.
@pytest.mark.parametrize('prog', PROGRAMS)
def test_top_runner(prog):
    # prog is the name of the file
    os.makedirs(BUILD_DIR / prog, exist_ok=True)
    shutil.copy(ROOT / 'build' / 'sw' / (prog + '.mem'), BUILD_DIR / prog / 'imem.mem')
    shutil.copy(ROOT / 'build' / 'sw' / (prog + '.bin'), BUILD_DIR / prog / 'imem.bin')

    waves = os.getenv("WAVES") == "1"
    runner = get_runner("verilator")
    runner.build(
        sources=sorted((ROOT / "rtl").glob("*.v")) + sorted((ROOT / "rtl").glob("*.sv")),
        hdl_toplevel=TOP,
        # parameters={"DIV_BITS": 4},
        build_dir=BUILD_DIR,
        waves=waves,
        always=True,    
    )
    runner.test(hdl_toplevel=TOP, test_module=Path(__file__).stem, waves=waves, test_dir= BUILD_DIR / prog, extra_env={"PROG":prog})


# if __name__ == "__main__":
#     os.makedirs(BUILD_DIR)
#     shutil.copy(ROOT / 'build' / 'sw' / 'imem.mem', BUILD_DIR / 'imem.mem')
