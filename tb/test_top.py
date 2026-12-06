import os
import shutil
import pytest
from pathlib import Path

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ClockCycles, FallingEdge
from cocotb_tools.runner import get_runner

from unicorn import Uc, UC_ARCH_RISCV, UC_MODE_RISCV32
from unicorn.riscv_const import UC_RISCV_REG_X0, UC_RISCV_REG_X1


ROOT = Path(__file__).resolve().parent.parent
TOP = "Top_Module"
PROG = "test"
BUILD_DIR = ROOT / "build" / "sim" / TOP
CLK_PERIOD_NS = 10

PROGRAMS = sorted(p.stem for p in (ROOT / 'software').glob("*.S"))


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
        instr = dp.instr.value.to_unsigned()
        rd = (instr >> 7) & 0x1F  # rd field, instr[11:7]
        dut._log.info(
            f"pc={dp.pc.value.to_unsigned():08x} "
            f"instr={instr:08x} "
            f"RegWrite={dut.RegWrite.value} ALUSrc={dut.ALUSrc.value} "
            f"ResultSrc={dut.ResultSrc.value} "
            f"alu={dp.alu_result.value.to_unsigned():08x} "
            f"wb=x{rd}<-{dp.rf_write.value.to_unsigned():08x}"
        )


# cocotb test names must not start with "test_", or pytest will try to run them too.
@cocotb.test()
async def load_instruction(dut):
    await reset(dut)

    dut._log.info(dut.dp.imem.RAM[0])

    await trace(dut, 6)
    x0 = dut.dp.rfile.registers[0].value.to_signed()
    assert x0 == 0
    x1 = dut.dp.rfile.registers[1].value.to_signed()
    x2 = dut.dp.rfile.registers[2].value.to_signed()
    x3 = dut.dp.rfile.registers[3].value.to_signed()
    assert x1 == 7
    assert x2 == 3
    assert x3 == 4




# pytest entry point: builds the RTL with Verilator, then runs the cocotb tests above.
@pytest.mark.parametrize('prog', PROGRAMS)
def test_top_runner(prog):
    # prog is the name of the file
    os.makedirs(BUILD_DIR / prog, exist_ok=True)
    shutil.copy(ROOT / 'build' / 'sw' / (prog + '.mem'), BUILD_DIR / prog / 'imem.mem')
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
    runner.test(hdl_toplevel=TOP, test_module=Path(__file__).stem, waves=waves, test_dir= BUILD_DIR / prog)


# if __name__ == "__main__":
#     os.makedirs(BUILD_DIR)
#     shutil.copy(ROOT / 'build' / 'sw' / 'imem.mem', BUILD_DIR / 'imem.mem')
