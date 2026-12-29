#ifndef REFERENCE_MODEL_H
#define REFERENCE_MODEL_H

#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

#define NPU_N 4

/*
 * C = A x B for 4x4 row-major matrices (element [i][j] is at i*4+j).
 *
 * Overflow: accumulation wraps modulo 2^32, like the RTL accumulator. It is
 * done in uint32_t because signed overflow is undefined behaviour in C. One
 * 4x4 INT8 product cannot overflow: its largest magnitude is 4*128*128 = 65536.
 */
void npu_reference_matmul(const int8_t a[NPU_N * NPU_N],
                          const int8_t b[NPU_N * NPU_N],
                          int32_t c[NPU_N * NPU_N]);

#ifdef __cplusplus
}
#endif

#endif
