# 4x4 INT8 Systolic Array NPU

A small output-stationary matrix-multiply unit in SystemVerilog. It computes
`C = A x B` for 4x4 signed INT8 matrices with INT32 results, and is checked
against a C reference model through DPI.

**Status:** all tests pass in simulation. Not synthesized, and never run on an FPGA.

## Layout

| Path | Contents |
|---|---|
| `rtl/npu_top.sv` | Top level: operand registers, input skew, controller, array |
| `rtl/systolic_controller.sv` | Start / clear / run / done sequencing |
| `rtl/systolic_array_4x4.sv` | 16 PEs and their interconnect |
| `rtl/processing_element.sv` | One PE: multiply, accumulate, forward |
| `rtl/mac_pe.sv` | Stand-alone MAC from the first bring-up step; not used by the array |
| `tb/` | Self-checking testbenches, scoreboard, DPI import |
| `c_model/` | C reference model and its own test |
| `debug/` | Reproducer for the array bring-up failure |
| `docs/` | Architecture, design decisions, verification plan, results |

## Requirements

Ubuntu 24.04 (WSL2 works), Verilator 5.020, GCC, Make. GTKWave is optional.

    sudo apt install verilator g++ make gtkwave

## Build and run

    make test       # C model, MAC, PE, array, top level
    make array      # one stage: cmodel, mac, pe, array or top
    make waves      # writes sim/waves/*.vcd
    make mutation   # plants RTL bugs and confirms the tests catch them
    make isolate    # reproduces the original array failure and its fix
    make clean

Every command exits non-zero on failure. Builds use `-Wall` with no warnings
suppressed. View a waveform with `gtkwave sim/waves/tb_npu_top.vcd`.

## Using `npu_top`

1. While `busy` is low, present `a_matrix` and `b_matrix` and raise `start` for one clock.
2. The operands are captured on that edge and may change afterwards.
3. `done` pulses for one clock, 11 clocks after the accepting edge.
4. `c_matrix` is valid while `result_valid` is high, until the next accepted `start`.

Element `[i][j]` is row `i`, column `j`. Read results as `$signed(c_matrix[i][j])`,
because an element of a packed array is unsigned in SystemVerilog.

## Limitations

- Fixed 4x4 size. Larger matrices need external tiling, and `npu_top` always
  clears first, so it cannot accumulate across tiles.
- One operation at a time: 12 clocks per matrix when run back to back.
- No bus interface, memory, activation function or requantization.
- Simulation only. No area, frequency or power figures exist.
