/* Checks the reference model itself against hand-computed results. */
#include <stdio.h>
#include <string.h>
#include "reference_model.h"

static int check(const char *name, const int8_t *a, const int8_t *b, const int32_t *want)
{
    int32_t got[16];
    npu_reference_matmul(a, b, got);
    int ok = memcmp(got, want, sizeof got) == 0;
    printf("%s reference model: %s\n", ok ? "PASS" : "FAIL", name);
    return !ok;
}

int main(void)
{
    const int8_t a[16] = {1,2,3,4, 5,6,7,8, -1,2,-3,4, 2,0,1,-2};
    const int8_t b[16] = {1,0,2,-1, 2,1,0,3, 0,-2,1,2, 1,1,-1,0};
    const int32_t c[16] = {9,0,1,11, 25,0,9,27, 7,12,-9,1, 0,-4,7,0};
    int8_t low[16], high[16];
    int32_t pos[16], neg[16];
    for (int n = 0; n < 16; n++) {
        low[n] = -128; high[n] = 127; pos[n] = 65536; neg[n] = -65024;
    }
    int bad = check("handoff matrices", a, b, c);
    bad += check("-128 x -128", low, low, pos);
    bad += check("127 x -128", high, low, neg);
    return bad != 0;
}
