# OpenPosit-RISCV

**A Plug-and-Play $\text{Posit}\langle 32, 3 \rangle$ Coprocessor for RISC-V with a C/GCC Intrinsic Library**

OpenPosit-RISCV bridges the gap between standalone Posit Verilog modules and real-world RISC-V software. It provides a complete, end-to-end stack:
- **Verilog RTL**: A verified $\text{Posit}\langle 32, 3 \rangle$ Multiplier, Adder/Subtractor, and MAC unit wrapped in a plug-and-play RISC-V `custom-0` (`0x0B`) coprocessor using the PicoRV32 PCPI interface.
- **C/GCC Intrinsic Library (`posit32.h`)**: Drop-in inline-assembly macros (`padd()`, `psub()`, `pmul()`, `pmac()`) using standard GCC `.insn` directives—no custom compiler patches required.
- **One-Click Simulation & FPGA Demo**: `Makefile` for Icarus Verilog / Verilator, a Python golden reference model, a Matrix Multiplication accuracy benchmark (Posit32 vs. IEEE-754 `float`), and a Vivado Tcl script.

---

## Architecture

```mermaid
flowchart LR
    C["C Program<br/>#include &quot;posit32.h&quot;<br/>pmul(a, b)"] -->|".insn r 0x0b, ..."| GCC["Standard RISC-V GCC"]
    GCC -->|"custom-0 insn"| CPU["RISC-V Core<br/>(e.g. PicoRV32)"]
    CPU -->|"PCPI Interface<br/>(pcpi_valid, rs1, rs2)"| COP["posit32_coproc"]
    COP --> DEC["posit32_decode"]
    DEC --> ALU["posit32_add / posit32_mul"]
    ALU --> ENC["posit32_encode (RNE)"]
    ENC -->|"pcpi_rd, pcpi_ready"| CPU
```

---

## Custom-0 Instruction Encoding

All instructions use the RISC-V `custom-0` major opcode (`0x0B` = `7'b0001011`), R-type format:

| Instruction | `funct7` | `funct3` | `opcode` | Operation |
| :--- | :--- | :--- | :--- | :--- |
| `padd rd, rs1, rs2` | `7'b0000000` | `3'b000` | `7'b0001011` | `rd = Posit32(rs1) + Posit32(rs2)` |
| `psub rd, rs1, rs2` | `7'b0000001` | `3'b000` | `7'b0001011` | `rd = Posit32(rs1) - Posit32(rs2)` |
| `pmul rd, rs1, rs2` | `7'b0000010` | `3'b000` | `7'b0001011` | `rd = Posit32(rs1) * Posit32(rs2)` |
| `pmac rd, rs1, rs2` | `7'b0000011` | `3'b000` | `7'b0001011` | `acc += Posit32(rs1) * Posit32(rs2); rd = acc` |

---

## Quick Start

### 1. Run the Python Golden Reference & Vector Generator
```bash
python scripts/posit_ref.py
```

### 2. Run RTL Simulation (Icarus Verilog or Verilator)
```bash
make sim        # Runs tb_posit32_coproc with Icarus Verilog
make verilator  # Runs Verilator C++ simulation
```

### 3. Use in Your C Code
```c
#include "posit32.h"

posit32_t dot_product_step(posit32_t a, posit32_t b, posit32_t acc) {
    posit32_t prod = pmul(a, b);
    return padd(acc, prod);
}
```

### 4. FPGA Synthesis (Vivado)
```bash
vivado -mode batch -source scripts/vivado_demo.tcl
```

#### Measured Vivado 2023.2 Synthesis Results (`posit32_coproc` on Artix-7 `xc7a35ticsg324-1L`)
| Resource / Metric | Value |
| :--- | :--- |
| **LUTs** | 2,304 |
| **Flip-Flops (FDRE)** | 133 |
| **DSP48E1** | 4 |
| **CARRY4** | 98 |
| **WNS (100 MHz target)** | -40.035 ns ($F_{\max} \approx 20\text{ MHz}$) |

---

## Repository Structure

```text
OpenPosit-RISCV/
├── rtl/                    # Synthesizable Verilog-2001 RTL
│   ├── posit32_decode.v    # Posit<32,3> decoder
│   ├── posit32_encode.v    # Posit<32,3> RNE encoder
│   ├── posit32_add.v       # Posit<32,3> adder/subtractor
│   ├── posit32_mul.v       # Posit<32,3> multiplier
│   └── posit32_coproc.v    # RISC-V custom-0 PCPI coprocessor
├── sw/
│   ├── include/posit32.h   # C/GCC inline-assembly intrinsics
│   └── benchmarks/         # Matrix Multiplication benchmark
├── tb/                     # Verilog & Verilator testbenches
├── scripts/                # Python golden model & Vivado Tcl
├── Makefile                # One-click build & simulation
└── .github/workflows/      # Automated CI
```

## License

MIT License. See [LICENSE](LICENSE) for details.
