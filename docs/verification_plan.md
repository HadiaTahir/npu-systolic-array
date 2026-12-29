# Verification plan

Each level is only trusted once the level below it passes.

| Level | Command | Expected values come from | Covers |
|---|---|---|---|
| C model | `make cmodel` | Hand-computed constants | Handoff matrices, both extremes |
| MAC | `make mac` | Constants | Reset, signs, accumulate, hold, clear, priorities |
| PE | `make pe` | Constants | As MAC, plus each valid alone, registered forwarding, forwarding during clear |
| Array | `make array` | Constants for the handoff case, testbench loop for the rest | See below |
| Top | `make top` | C model through DPI | See below |

**Array:** reset, handoff matrices, hold, clear, zero, -128 x -128, 127 x -128,
identity, accumulation without clear, A-only and B-only valid, reset and clear
in mid-operation, 500 random pairs, INT32 wraparound. Invalid lanes carry
non-zero junk, so a design that ignores valid fails.

**Top:** the same matrix extremes, handshake, operands changed while busy,
`start` while busy, 50 back-to-back operations, reset at each of 13 points of an
operation followed by recovery, 2000 random pairs. Change the number with
`scripts/run_sim.sh top +n=20000`.

## Scoreboard

`tb/scoreboard.sv` only watches `npu_top`'s ports. It calls the C model for each
accepted `start`, compares all 16 outputs on `done`, and checks the latency. The
testbench also checks how many comparisons took place, so a scoreboard that
never fires cannot pass.

## Testing the tests

`make mutation` plants 13 bugs, one at a time, and requires a test to fail.

## Testbench rules

- Drive inputs away from the rising edge that samples them.
- Drive multi-element signals from a clocked block, or write them whole.
  Never only element by element from an `initial` block (see `results.md`).
- Use `always #5 clk <= ~clk;` to avoid Verilator's `BLKSEQ` warning.

## Not covered

Functional coverage, assertions, formal proof, gate-level or timing simulation.
Verilator has two states, so unknown (X) values are not checked.
