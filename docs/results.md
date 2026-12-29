# Results

Run on 29 December 2026, Ubuntu 24.04, Verilator 5.020, GCC 13.3, `-Wall`, no
suppressed warnings. Reproduce with `make clean && make test`.

| Test | Result |
|---|---|
| C model | 3 of 3 cases pass |
| MAC | 10 of 10 checks pass |
| PE | 9 of 9 checks pass |
| 4x4 array | 8209 checks, 0 errors |
| `npu_top` against the C model | 2070 operations, 33120 elements, 0 errors |
| Mutation check | 13 of 13 planted bugs caught |

`make test` also passes on Verilator 5.040. No test is currently failing.

Handoff matrices, from the array:

```text
 9   0   1  11
25   0   9  27
 7  12  -9   1
 0  -4   7   0
```

## Waveform evidence

First operation in `sim/waves/tb_npu_top.vcd`, values just after each rising edge:

| Time | busy | done | clear | lane_valid | PE00 a_in | PE01 a_in | PE00 acc | PE33 acc |
|---|---|---|---|---|---|---|---|---|
| 25 | 1 | 0 | 1 | 0000 | 0 | 0 | 0 | 0 |
| 35 | 1 | 0 | 0 | 0001 | 1 | 0 | 0 | 0 |
| 45 | 1 | 0 | 0 | 0011 | 2 | 1 | 1 | 0 |
| 55 | 1 | 0 | 0 | 0111 | 3 | 2 | 5 | 0 |
| 65 | 1 | 0 | 0 | 1111 | 4 | 3 | 5 | 0 |
| 75 | 1 | 0 | 0 | 1110 | 0 | 4 | 9 | 0 |
| 105 | 1 | 0 | 0 | 0000 | 0 | 0 | 9 | -2 |
| 125 | 1 | 0 | 0 | 0000 | 0 | 0 | 9 | 0 |
| 135 | 0 | 1 | 0 | 0000 | 0 | 0 | 9 | 0 |

PE01 sees each A value one clock after PE00. PE00 builds 1, 5, 5, 9. `done`
rises 11 clocks after the start edge at time 25.

## The array bring-up failure

**Symptom.** `C00` was 0 instead of 9. The testbench and the DUT ports showed
A=1 and valid=1, while PE00 showed 0 for both.

**Cause.** A scheduling fault in Verilator 5.020, not the array wiring. If an
`initial` block writes a signal only piece by piece (array elements or
bit-selects), logic that depends only on that signal is not re-evaluated. The
port changes, but `assign a_bus[i][0] = a_in[i]` keeps its old value.

**Evidence** (`make isolate`):

| Experiment | 5.020 | 5.040 |
|---|---|---|
| Minimal case, element writes only | wrong | correct |
| Minimal case, plus one whole-vector write | correct | correct |
| 4x4, element writes | 12 of 16 wrong | 0 wrong |
| 4x4, same wiring, registered driver | 0 wrong | 0 wrong |

During the investigation, packed and unpacked ports and buses, in all four
combinations, failed with element writes and passed with a registered driver.
A blocking clock made no difference. Icarus Verilog 12 also gave the correct
answer on the minimal case.

**Why the MAC and PE tests passed.** Their inputs are scalars, written whole.

**Fix.** The testbench drives the array from `always_ff @(negedge clk)`. With
packed signals, one whole write such as `a_in = '0;` in the same `initial` block
also works. It does not help unpacked arrays, which are written per element.

**Limit of this finding.** The original testbench was not available. The failure
was reproduced from the description, with the same symptoms.

## Known limitations

Simulation only: no synthesis, timing closure, FPGA run or performance data.
See `verification_plan.md` for what is not covered.
