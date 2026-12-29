# Architecture

## Block diagram

```text
 a_matrix, b_matrix          start
        |                      |
        v                      v
 +--------------+  load  +------------+---> busy, done, result_valid
 | operand regs |<-------| controller |
 +--------------+        +------------+
        |                  |        |
        v     skew_index,  |        | array_clear
 +--------------+ lane_valid        |
 |  input skew  |<---------+        |
 +--------------+                   |
   | a_lane  | b_lane               |
   v         v                      v
 +-----------------------------------+
 |        systolic_array_4x4         |---> c_matrix
 +-----------------------------------+

              b[0]  b[1]  b[2]  b[3]
               |     |     |     |
   a[0] --->  PE00->PE01->PE02->PE03     A moves right
               |     |     |     |       B moves down
   a[1] --->  PE10->PE11->PE12->PE13     C stays in the PE
               |     |     |     |
   a[2] --->  PE20->PE21->PE22->PE23
               |     |     |     |
   a[3] --->  PE30->PE31->PE32->PE33
```

## Processing element

On each clock a PE registers A to its right neighbour and B to the one below.
If both valids are high it also adds `A x B` to its accumulator. `rst` zeroes
everything. `clear` zeroes only the accumulator, and forwarding continues.

## Why the inputs are skewed

`C[i][j]` is the sum over `k` of `A[i][k] x B[k][j]`. PE(i,j) is `j` registers
from the left edge and `i` registers from the top edge.

- `A[i][k]` enters row `i` at cycle `k+i` and reaches PE(i,j) at `k+i+j`.
- `B[k][j]` enters column `j` at cycle `k+j` and reaches PE(i,j) at `k+j+i`.

Both arrive together, so every PE always multiplies a matching pair.
Row `i` and column `i` have the same delay, so one `lane_valid[i]` serves both.

## Latency

The last product is `k=3` at PE(3,3): cycle `3+3+3 = 9`, so the array needs 10
cycles, numbered 0 to 9.

| Clock edge | Event |
|---|---|
| 0 | `start` accepted, operands captured |
| 1 | Accumulators cleared |
| 2 to 11 | Cycles 0 to 9 accumulate; `done` and `result_valid` go high after edge 11 |
| 12 | `done` sampled by the user; a new `start` can be accepted on this edge |

Back-to-back throughput is therefore one matrix every 12 clocks.
