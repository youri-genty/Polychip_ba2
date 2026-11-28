# SPDX-FileCopyrightText: © 2024 Tiny Tapeout
# SPDX-License-Identifier: Apache-2.0

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ClockCycles


@cocotb.test()
async def test_project(dut):
    dut._log.info("Start")

    # 25.175 MHz VGA clock -> ~40 ns period
    clock = Clock(dut.clk, 40, units="ns")
    cocotb.start_soon(clock.start())

    # Reset
    dut._log.info("Reset")
    dut.ena.value = 1
    dut.ui_in.value = 0
    dut.uio_in.value = 0
    dut.rst_n.value = 0
    await ClockCycles(dut.clk, 10)
    dut.rst_n.value = 1
    await ClockCycles(dut.clk, 10)

    # Only uio[7] (audio) is an output
    assert dut.uio_oe.value == 0x80, f"uio_oe = {dut.uio_oe.value}"

    # hsync (uo_out[7]) must go low once per line (800 clock cycles)
    hsync_low = 0
    for _ in range(1600):
        await ClockCycles(dut.clk, 1)
        if not (int(dut.uo_out.value) >> 7) & 1:
            hsync_low += 1
    dut._log.info(f"hsync low for {hsync_low} cycles over 2 lines")
    assert 150 < hsync_low < 250, "hsync pulse missing or wrong width (expected ~2 x 96)"

    # Press START (ui_in[6]): leaves the title screen, no music yet
    dut.ui_in.value = 0b0100_0000
    await ClockCycles(dut.clk, 10)
    dut.ui_in.value = 0
    await ClockCycles(dut.clk, 10)
    # Internal signals only exist in the RTL test (not in the gate-level test)
    try:
        started = dut.user_project.started.value
        playing = dut.user_project.grid.playing.value
    except AttributeError:
        started = playing = None
    if started is not None:
        assert started == 1, "START did not leave the title screen"
        assert playing == 0, "the first START should not play music"

    dut._log.info("Done")
