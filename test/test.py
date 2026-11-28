import cocotb
from cocotb.triggers import Timer


class CRC16Tester:
    def __init__(self, dut):
        self.dut = dut

    async def cycle(self):
        self.dut.clk.value = 0
        await Timer(5, unit="ns")
        self.dut.clk.value = 1
        await Timer(5, unit="ns")
        self.dut.clk.value = 0

    async def reset(self):
        self.dut.clk.value = 0
        self.dut.rst_n.value = 0
        self.dut.ena.value = 1
        self.dut.ui_in.value = 0
        self.dut.uio_in.value = 0

        await self.cycle()
        await self.cycle()

        self.dut.rst_n.value = 1
        await self.cycle()

    async def start_transaction(self, poly_sel, check_mode):
        value = (poly_sel << 3) | (check_mode << 4)

        self.dut.ui_in.value = value | (1 << 2)
        await self.cycle()

        self.dut.ui_in.value = value
        await self.cycle()

    async def send_bit(self, bit):
        self.dut.ui_in.value = bit | (1 << 1)
        await self.cycle()

        self.dut.ui_in.value = 0
        await self.cycle()

    async def send_message(self, message):
        for byte in message:
            for i in range(7, -1, -1):
                await self.send_bit((byte >> i) & 1)

    async def finish_transaction(self):
        self.dut.ui_in.value = 1 << 5
        await self.cycle()

        self.dut.ui_in.value = 0
        await self.cycle()

    async def read_crc(self):
        result = 0

        for _ in range(16):
            self.dut.ui_in.value = 1 << 6
            await Timer(1, unit="ns")

            bit = int(self.dut.uo_out.value) & 1
            result = (result << 1) | bit

            await self.cycle()

            self.dut.ui_in.value = 0
            await self.cycle()

        return result

    async def send_crc(self, crc):
        for i in range(15, -1, -1):
            await self.send_bit((crc >> i) & 1)


@cocotb.test()
async def crc16_pin_level_test(dut):
    tester = CRC16Tester(dut)

    # Initialize inputs before checking outputs
    dut.clk.value = 0
    dut.rst_n.value = 0
    dut.ena.value = 1
    dut.ui_in.value = 0
    dut.uio_in.value = 0

    await Timer(2, unit="ns")

    # Check unused bidirectional pins
    assert int(dut.uio_oe.value) == 0
    assert int(dut.uio_out.value) == 0

    # Test 1: CRC-16/CCITT-FALSE generation
    await tester.reset()
    await tester.start_transaction(poly_sel=0, check_mode=0)
    await tester.send_message(b"123456789")
    await tester.finish_transaction()

    crc = await tester.read_crc()
    assert crc == 0x29B1, f"CCITT-FALSE expected 29B1, got {crc:04X}"
    assert (int(dut.uo_out.value) >> 2) & 1 == 1

    # Test 2: CRC-16/BUYPASS generation
    await tester.reset()
    await tester.start_transaction(poly_sel=1, check_mode=0)
    await tester.send_message(b"123456789")
    await tester.finish_transaction()

    crc = await tester.read_crc()
    assert crc == 0xFEE8, f"BUYPASS expected FEE8, got {crc:04X}"

    # Test 3: CCITT-FALSE valid CRC checking
    await tester.reset()
    await tester.start_transaction(poly_sel=0, check_mode=1)
    await tester.send_message(b"123456789")
    await tester.send_crc(0x29B1)
    await tester.finish_transaction()

    assert (int(dut.uo_out.value) >> 2) & 1 == 1
    assert (int(dut.uo_out.value) >> 3) & 1 == 0

    # Test 4: BUYPASS valid CRC checking
    await tester.reset()
    await tester.start_transaction(poly_sel=1, check_mode=1)
    await tester.send_message(b"123456789")
    await tester.send_crc(0xFEE8)
    await tester.finish_transaction()

    assert (int(dut.uo_out.value) >> 2) & 1 == 1
    assert (int(dut.uo_out.value) >> 3) & 1 == 0

    # Test 5: Corrupted CRC must be detected
    await tester.reset()
    await tester.start_transaction(poly_sel=0, check_mode=1)
    await tester.send_message(b"123456789")
    await tester.send_crc(0x29B0)
    await tester.finish_transaction()

    assert (int(dut.uo_out.value) >> 2) & 1 == 1
    assert (int(dut.uo_out.value) >> 3) & 1 == 1

    dut._log.info("ALL CRC-16 PIN-LEVEL TESTS PASSED")
