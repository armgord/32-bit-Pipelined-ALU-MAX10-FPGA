# 32-bit Pipelined ALU on Intel MAX 10 FPGA

A registered, multi-unit **32-bit ALU datapath** built in Intel Quartus Prime for a **MAX 10** FPGA. It combines a hierarchically designed ripple-carry adder, a full magnitude comparator that produces condition codes, a pipelined square-root unit, and a pipelined multiplier feeding on-chip RAM, with an instruction-controlled output multiplexer selecting the result.

Built for the **FPGA Design for Embedded Systems** specialization from the **University of Colorado Boulder** (Coursera).

---

## Architecture

```mermaid
flowchart LR
    A[A 31:0] --> ADD[Add32<br/>32-bit ripple-carry adder]
    B[B 31:0] --> ADD
    CIN[Cin] --> ADD
    ADD --> SUM[Sum 31:0, Cout]

    A --> CMP[Binary_Comparator<br/>32-bit]
    B --> CMP
    CMP --> CC[DFF] --> CCOUT[CCout 5:0]

    A --> SQRT[SQRT<br/>ALTSQRT, 8-stage pipeline]

    ADD --> MUX[MUX4X<br/>16-bit 4:1]
    SQRT --> MUX
    IR[IR 1:0] --> MUX
    MUX --> ALU[ALUout 15:0]

    DA[dataa 7:0] --> MULT[mult<br/>LPM_MULT 8x8, 2-stage]
    DB[datab 7:0] --> MULT
    MULT --> RAM[ram<br/>32 x 16 dual-port]
    RAM --> Q[q 15:0]
```

All inputs and results pass through D flip-flops, so every functional unit sits between register stages and the datapath runs from a single clock (`clk1`).

### Functional units

| Unit | Source | Description |
|---|---|---|
| **Add32** | `Add32.bdf` → `Add8.bdf` → `Add1.bdf` | 32-bit ripple-carry adder built bottom-up: a gate-level 1-bit full adder (XOR/AND/OR), chained 8× into an 8-bit adder, chained 4× into 32 bits. Outputs `Sum[31:0]` and `Cout` |
| **Binary_Comparator** | `comparator.vhd` | Generic-width (32-bit) magnitude comparator producing six flags: `>`, `=`, `<`, `≥`, `≠`, `≤`, registered onto `CCout[5:0]` |
| **SQRT** | `SQRT.v` (ALTSQRT IP) | 32-bit integer square root, 16-bit root and 17-bit remainder, 8 pipeline stages |
| **mult** | `mult.vhd` (LPM_MULT IP) | 8×8 → 16-bit multiplier, 2 pipeline stages, mapped to an embedded hardware multiplier |
| **ram** | `ram.vhd` (on-chip RAM IP) | 32-word × 16-bit dual-port RAM storing multiplier results, read back on `q[15:0]` |
| **MUX4X** | `GenMux.vhd` | Generic-width 4:1 multiplexer (16-bit here); `IR[1:0]` selects which unit's result drives `ALUout[15:0]` |

### Top-level I/O

| Port | Dir | Width | Function |
|---|---|---|---|
| `clk1` | in | 1 | System clock |
| `reset_n` | in | 1 | Active-low reset |
| `A`, `B` | in | 32 | ALU operands |
| `Cin` | in | 1 | Adder carry-in |
| `IR` | in | 2 | Output select (operation code) |
| `dataa`, `datab` | in | 8 | Multiplier operands |
| `wraddress`, `rdaddress` | in | 5 | RAM write/read addresses |
| `wren` | in | 1 | RAM write enable |
| `Sum`, `Cout` | out | 32 / 1 | Adder result and carry-out |
| `CCout` | out | 6 | Comparator condition codes |
| `ALUout` | out | 16 | Selected ALU result |
| `q` | out | 16 | RAM read data |

---

## Implementation Results

Target: **Intel MAX 10 `10M08DAF484C8GES`**, Quartus Prime 16.1 Lite. Results come from Quartus compilation and timing analysis; the design has not been run on a physical board.

| Resource | Used |
|---|---|
| Logic elements | 728 / 8,064 (9 %) |
| Registers | 297 |
| Embedded 9-bit multipliers | 1 / 48 |
| Memory bits | 512 |
| Pins | 167 / 250 (67 %) |

**Timing (TimeQuest, slow 1200 mV model):** Fmax ≈ **36.8 MHz** at 85 °C and ≈ 38.4 MHz at 0 °C. The `.sdc` constrains `clk1` to 125 MHz (8 ns), which the design does not yet meet; the long path is the 32-bit ripple-carry chain (see *Future Work*).

---

## Repository Layout

```
Schematic/        Main project: ALU top level (pipemult.bdf) and all submodules
  pipemult.qpf      Quartus project (active revision: pipemult2)
  pipemult2.qsf     ALU revision settings
  pipemult2.sdc     Timing constraints
  pipemult.bdf      Top-level schematic
  Add1/8/32.bdf     Hierarchical adder
  comparator.vhd    Comparator
  GenMux.vhd        4:1 mux
  SQRT.v, mult.vhd, ram.vhd   Quartus IP cores
  simulation/       ModelSim scripts
VHDL/, Verilog/   HDL versions of the base pipelined-multiplier lab
```

The `pipemult` revision is the course's base pipelined-multiplier lab; **`pipemult2`** is the extended ALU described above.

---

## Building

**Requirements:** Intel Quartus Prime Lite (16.1 or newer; newer versions will offer to migrate the project) and ModelSim–Intel FPGA Edition for simulation.

1. Open `Schematic/pipemult.qpf` in Quartus.
2. Select the **`pipemult2`** revision (*Project → Revisions*).
3. Run **Processing → Start Compilation**.
4. Review timing in **Tools → Timing Analyzer**.

### Simulation

From Quartus, run **Tools → Run Simulation Tool → RTL Simulation**, or execute the generated script in ModelSim:

```tcl
do Schematic/simulation/modelsim/pipemult2_run_msim_rtl_vhdl.do
```

---

## Future Work

- **Faster adder:** replace the ripple-carry chain with a carry-lookahead or carry-select adder, or pipeline the add across stages, to close timing at 125 MHz.
- **Wider multiplier:** extend the 8×8 multiplier to 32×32 to match the ALU operand width.
- **Self-checking testbench:** add an HDL testbench with expected-value checks for each unit.
- **Processor integration:** connect the ALU to a NIOS II soft processor in Platform Designer, as a custom instruction or Avalon-MM peripheral.

---

## Acknowledgments

- University of Colorado Boulder, *FPGA Design for Embedded Systems* specialization (Coursera).
- Base `pipemult` lab files © Intel (formerly Altera), provided as course material.

**Author:** Armando Gordillo Ramírez
