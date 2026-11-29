# Configurable CRC-16 Hardware Engine

A configurable serial CRC-16 generator and checker implemented in Verilog for TinyTapeout using the SKY130A PDK.

## 1. Project Overview

The Configurable CRC-16 Hardware Engine is a digital hardware implementation of a Cyclic Redundancy Check (CRC) generator and checker. It supports two selectable CRC-16 configurations using a shared 16-bit CRC datapath.

The design processes input data serially, one bit per valid clock cycle, and generates a 16-bit CRC checksum. It also supports checking received data against an existing CRC value to detect transmission errors.

The project is implemented using Verilog HDL and targets the TinyTapeout platform with the SKY130 standard-cell library.

## 2. Supported CRC Configurations

The hardware supports two selectable CRC configurations:

| Parameter | CRC-16/CCITT-FALSE | CRC-16/BUYPASS |
|---|---|---|
| Polynomial | 0x1021 | 0x8005 |
| Initial value | 0xFFFF | 0x0000 |
| Input reflection | No | No |
| Output reflection | No | No |
| Final XOR | 0x0000 | 0x0000 |
| Check value ("123456789") | 0x29B1 | 0xFEE8 |

The polynomial selection input determines which CRC configuration is used for a transaction.

## 3. Architecture

The design consists of three main Verilog modules.

### CRC-16 Core (`crc16_core.v`)

The CRC core implements the 16-bit CRC calculation.

Its main operations include:
- Serial input processing.
- Feedback generation using the most significant CRC bit and incoming data bit.
- Polynomial-based XOR operation.
- CRC register updating on each valid input bit.

The core uses a shared datapath for both supported polynomial configurations.

### CRC Controller (`crc16_controller.v`)

The controller manages the complete CRC operation.

It implements a finite state machine with three states:

- **IDLE:** Waits for a new transaction and captures the selected CRC configuration.
- **ACTIVE:** Processes incoming data bits and updates the CRC core.
- **DONE:** Completes CRC generation or checking and makes the result available.

The controller also manages the busy, done, error and serial CRC output signals.

### TinyTapeout Top Module (`project.v`)

The top-level module integrates the CRC core and controller and connects them to the TinyTapeout interface.

It handles input and output pin mapping, reset, clock enable and unused bidirectional pins.

## 4. Pin Configuration

### Input Pins

| Pin | Signal | Description |
|---|---|---|
| ui[0] | DATA_IN | Serial input data bit |
| ui[1] | DATA_VALID | Indicates valid input data |
| ui[2] | START | Starts a new CRC transaction |
| ui[3] | POLY_SEL | Selects the CRC polynomial |
| ui[4] | CHECK_MODE | Selects generation or checking mode |
| ui[5] | FINISH | Indicates the end of input data |
| ui[6] | READ_NEXT | Requests the next CRC output bit |
| ui[7] | Unused | Not used |

### Output Pins

| Pin | Signal | Description |
|---|---|---|
| uo[0] | CRC_SERIAL_OUT | Serial CRC output |
| uo[1] | BUSY | Indicates an active transaction |
| uo[2] | DONE | Indicates transaction completion |
| uo[3] | ERROR | Indicates CRC verification failure |
| uo[7:4] | Unused | Driven low |

All bidirectional pins are unused.

## 5. Operating Modes

### CRC Generation Mode

1. Select the required CRC polynomial.
2. Assert START to initiate a transaction.
3. Supply serial data bits with DATA_VALID asserted.
4. Assert FINISH after the final data bit has been processed.
5. The controller completes the CRC calculation and stores the resulting 16-bit checksum.
6. Use READ_NEXT to retrieve the CRC serially through CRC_SERIAL_OUT.

### CRC Checking Mode

1. Select the CRC polynomial and enable CHECK_MODE.
2. Start a new transaction.
3. Supply the message data and its received CRC serially.
4. Assert FINISH after the complete input sequence.
5. The controller evaluates the final CRC remainder.
6. ERROR indicates whether verification failed.

A zero CRC remainder indicates a successful check; a nonzero remainder indicates an error.

## 6. Verification

The design was verified using Icarus Verilog and Cocotb.

The testbench performs pin-level verification of the complete TinyTapeout top-level module.

The following test cases were covered:

1. CRC-16/CCITT-FALSE generation.
2. CRC-16/BUYPASS generation.
3. Valid CRC-16/CCITT-FALSE checking.
4. Valid CRC-16/BUYPASS checking.
5. Corrupted CRC detection.

Reference test vector:

- Input message: ASCII "123456789"
- CCITT-FALSE expected CRC: 0x29B1
- BUYPASS expected CRC: 0xFEE8

All CRC pin-level test cases passed.

Gate-level simulation was also completed successfully.

## 7. ASIC Implementation

The project was implemented for TinyTapeout using the SKY130A PDK.

Physical implementation and verification were performed through the TinyTapeout GitHub Actions flow.

Implementation stages included:

- RTL synthesis.
- Standard-cell mapping.
- Floorplanning and placement.
- Clock-tree synthesis.
- Global and detailed routing.
- Timing analysis.
- GDS generation.

### Implementation Results

- TinyTapeout GDS build: Passed.
- TinyTapeout precheck: Passed.
- Gate-level simulation: Passed.
- Magic DRC errors: 0.
- LVS errors: 0.
- Setup timing violations: 0.
- Hold timing violations: 0.

The final static timing reports also show maximum-slew violations at the slow process corners. These are documented as remaining physical-design limitations.

The final GDS submission package was generated successfully.

## 8. Tools and Technologies

- **HDL:** Verilog
- **Verification:** Cocotb, Icarus Verilog
- **Waveform Analysis:** GTKWave
- **Technology:** SKY130A
- **ASIC Implementation:** TinyTapeout GDS flow
- **Version Control:** Git and GitHub
- **Automation:** GitHub Actions

## 9. Repository Structure

```text
crc16-tinytapeout/
│
├── src/
│   ├── project.v
│   ├── crc16_core.v
│   └── crc16_controller.v
│
├── test/
│   ├── test.py
│   ├── tb.v
│   ├── Makefile
│   └── requirements.txt
│
├── .github/
│   └── workflows/
│
├── docs/
│   └── info.md
│
├── info.yaml
├── README.md
└── .gitignore
