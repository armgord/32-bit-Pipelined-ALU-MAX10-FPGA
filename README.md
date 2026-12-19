# 32-bit Pipelined ALU on Intel MAX 10 FPGA

A registered, multi-unit **32-bit ALU datapath** built in Intel Quartus Prime for a **MAX 10** FPGA. It combines a 32-bit adder mapped to the FPGA's carry chains, a full magnitude comparator that produces condition codes, a pipelined square-root unit, and a pipelined multiplier feeding on-chip RAM, with an instruction-controlled output multiplexer selecting the result.

Built for the **FPGA Design for Embedded Systems** specialization from the **University of Colorado Boulder** (Coursera).

---

## Architecture

```mermaid
flowchart LR
    A[A 31:0] --> ADD[Add32<br/>32-bit carry-chain adder]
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
    MUX --> OREG[DFF] --> ALU[ALUout 15:0]

    DA[dataa 7:0] --> MULT[mult<br/>LPM_MULT 8x8, 2-stage]
    DB[datab 7:0] --> MULT
    MULT --> RAM[ram<br/>32 x 16 dual-port]
    RAM --> Q[q 15:0]
```

All inputs and results pass through D flip-flops, so every functional unit sits between register stages and the datapath runs from a single clock (`clk1`).

### Functional units

| Unit | Source | Description |
|---|---|---|
| **Add32** | `Add32.vhd` | 32-bit adder written with `+`, so Quartus maps it to the dedicated carry chain. Same ports as the original gate-level ripple-carry schematic (`old_adder/Add32.bdf` → `Add8.bdf` → `Add1.bdf`), which it replaced. Outputs `Sum[31:0]` and `Cout` |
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

Target: **Intel MAX 10 `10M08DAF484C8G`**, Quartus Prime Lite 25.1, final timing models, slow 1200 mV 85 °C corner. The `.sdc` constrains `clk1` to 125 MHz (8 ns), with 3 ns input and 2 ns output delays and `derive_clock_uncertainty`. Results come from compilation and timing analysis; the design has not been run on a physical board.

### Timing closure

| Step | Worst setup slack | Fmax | Logic elements | Limiting path |
|---|---|---|---|---|
| Baseline (gate-level ripple-carry adder) | −3.863 ns | 84.3 MHz | 631 | `A`/`B` registers → adder → `Sum` register |
| Carry-chain adder + registered `ALUout` + fast output registers | −0.083 ns overall, **+0.089 ns register-to-register** | 123.7 MHz | 566 | register → output pin |

1. **Adder.** The original adder was drawn from XOR/AND/OR gates, so the carry was built from ordinary logic cells. Rewriting it with `+` lets Quartus use the dedicated carry chain. The new adder is checked by `tb/tb_add32.vhd`, which compares it bit for bit against full-adder equations on corner cases and 10,000 random vectors.
2. **Output register.** `ALUout` came straight from the output mux, so the select register, adder and square root all had paths to the pins. A 16-bit register (`alu_out_reg`) now sits between the mux and the pins, adding one cycle of latency.
3. **Fast output registers.** `FAST_OUTPUT_REGISTER` places the output registers in the I/O cells next to the pins.

All register-to-register paths now meet 125 MHz; the worst internal path is inside the ALTSQRT pipeline. The remaining violation, at most 83 ps, is register-to-pin: the MAX 10 output buffer delay at the slow corner plus the 2 ns output delay assumed in the `.sdc`. Meeting it would need a board-level change (such as a smaller external output delay or higher drive strength), so the constraint was left as it is.

The original Quartus 16.1 build reported 36.8 MHz for the same baseline design. Newer Quartus retimes the ripple-carry chain much better, so the numbers above are all from 25.1 for a fair comparison.

---

## Repository Layout

```
Schematic/        Main project: ALU top level (pipemult.bdf) and all submodules
  pipemult.qpf      Quartus project (active revision: pipemult2)
  pipemult2.qsf     ALU revision settings
  pipemult2.sdc     Timing constraints
  pipemult.bdf      Top-level schematic
  Add32.vhd         Carry-chain adder
  old_adder/        Original gate-level ripple-carry adder (Add1/8/32.bdf)
  tb/tb_add32.vhd   Self-checking adder testbench
  comparator.vhd    Comparator
  GenMux.vhd        4:1 mux
  SQRT.v, mult.vhd, ram.vhd   Quartus IP cores
VHDL/, Verilog/   HDL versions of the base pipelined-multiplier lab
```

The `pipemult` revision is the course's base pipelined-multiplier lab; **`pipemult2`** is the extended ALU described above.

---

## Building

**Requirements:** Intel Quartus Prime Lite (built with 25.1). For the testbench, any VHDL simulator, for example Questa–Intel FPGA Starter Edition or GHDL.

1. Open `Schematic/pipemult.qpf` in Quartus.
2. Select the **`pipemult2`** revision (*Project → Revisions*).
3. Run **Processing → Start Compilation**.
4. Review timing in **Tools → Timing Analyzer**.

### Adder testbench

With GHDL:

```
ghdl -a Schematic/Add32.vhd Schematic/tb/tb_add32.vhd
ghdl -e tb_add32
ghdl -r tb_add32
```

It prints `PASS: 10016 tests` or the number of failures.

---

## Future Work

- **Square root:** deepen the ALTSQRT pipeline, the current worst register-to-register path.
- **Wider multiplier:** extend the 8×8 multiplier to 32×32 to match the ALU operand width.
- **More testbenches:** the adder is self-checked; the comparator, mux and full datapath are not yet.
- **Processor integration:** connect the ALU to a NIOS II soft processor in Platform Designer, as a custom instruction or Avalon-MM peripheral.

---

## Acknowledgments

- University of Colorado Boulder, *FPGA Design for Embedded Systems* specialization (Coursera).
- Base `pipemult` lab files © Intel (formerly Altera), provided as course material.

**Author:** Armando Gordillo Ramírez
