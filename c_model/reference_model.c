#include "reference_model.h"

void npu_reference_matmul(const int8_t a[NPU_N * NPU_N],
                          const int8_t b[NPU_N * NPU_N],
                          int32_t c[NPU_N * NPU_N])
{
    for (int i = 0; i < NPU_N; i++) {
        for (int j = 0; j < NPU_N; j++) {
            uint32_t sum = 0;
            for (int k = 0; k < NPU_N; k++) {
                int32_t product = (int32_t)a[i * NPU_N + k] * b[k * NPU_N + j];
                sum += (uint32_t)product;
            }
            c[i * NPU_N + j] = (int32_t)sum;
        }
    }
}
