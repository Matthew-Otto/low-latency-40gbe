import cocotb
import random
import time
from cocotb.triggers import Timer, ReadOnly, ReadWrite, ClockCycles, RisingEdge, FallingEdge
from cocotb.clock import Clock


async def reset(dut):
    await RisingEdge(dut.clk)
    dut.reset.value = 1
    await ClockCycles(dut.clk, 5)
    dut.reset.value = 0
    print("DUT reset")


async def insert_marker(dut, iters, channel, skew):
    markers = [
        (0x00B8896F00477690 << 2) + 0b01,
        (0x00193B0F00E6C4F0 << 2) + 0b01,
        (0x00649A3A009B65C5 << 2) + 0b01,
        (0x00C2865D003D79A2 << 2) + 0b01,
    ]

    markers = [
        (1 << 66) - 1,
        (1 << 66) - 1,
        (1 << 66) - 1,
        (1 << 66) - 1,
    ]

    dut.marker_detect[channel].value = 0
    for _ in range(skew):
        dut.skewed_data[channel].value = random.getrandbits(66)
        await RisingEdge(dut.clk)

    for i in range(iters):
        dut.marker_detect[channel].value = 1
        dut.skewed_data[channel].value = markers[channel]
        dut.marker_idx[channel].value = channel
        await RisingEdge(dut.clk)

        dut.marker_detect[channel].value = 0
        for j in range(10):
            dut.skewed_data[channel].value = i*10+j # random.getrandbits(66)
            await RisingEdge(dut.clk)




@cocotb.test()
async def test_deskew(dut):
    #dut._log.setLevel("DEBUG")

    seed = int(time.time())
    random.seed(seed)
    print(f"using seed: {seed}")

    iters = 1000

    cocotb.start_soon(Clock(dut.clk, 2, unit="ps").start())
    await reset(dut)

    
    c0 = cocotb.start_soon(insert_marker(dut, iters, 0, 0))
    c1 = cocotb.start_soon(insert_marker(dut, iters, 1, 2))
    c2 = cocotb.start_soon(insert_marker(dut, iters, 2, 3))
    c3 = cocotb.start_soon(insert_marker(dut, iters, 3, 3))

    await c0
    await c1
    await c2
    await c3
