# Design decisions

| Decision | Why | Cost |
|---|---|---|
| Output-stationary | Each result builds up in one PE, so wide 32-bit sums never move; only 8-bit operands do | Results must be read from all 16 PEs at the end |
| INT8 operands | Common inference precision; small multipliers | Real networks need quantization, which is not included |
| INT16 product | Holds every INT8 product, including -128 x -128 = 16384 | None |
| INT32 accumulator | One 4x4 result is at most 65536 in magnitude, so a single operation cannot overflow | Wider than a single 4x4 needs; leaves room for longer sums |
| Wraparound, no saturation | Matches the specification and plain two's-complement hardware | Overflow is silent. It needs at least 131072 worst-case products without a clear |
| Synchronous reset and clear | One clock domain, simple timing | Needs a running clock |
| Clear does not stop forwarding | A PE's data path stays independent of its accumulator | The controller must clear before operands enter, and it does |
| Valid travels with each operand | A PE needs no knowledge of its position or of the schedule | Two extra registers per PE |
| Operands captured on `start` | The user may change the inputs straight away | 256 register bits |
| Separate clear cycle | Keeps the controller simple | One clock per operation |
| Skew in `npu_top`, not in the array | The array keeps the specified interface and the controller stays small | Array users must skew their own inputs |
| Packed ports on the array | Allows whole-vector writes from testbenches (see `results.md`) | Element reads are unsigned; use `$signed()` |
| Edge outputs folded into `unused_edges` | Documents that they are dropped on purpose, without suppressing a warning | One unused net |
