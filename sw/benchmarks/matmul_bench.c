#include <stdint.h>
#include "posit32.h"

#define N 4

/**
 * 4x4 Matrix Multiplication using Posit<32,3> hardware intrinsics.
 * C = A * B
 */
void matmul_posit32(const posit32_t A[N][N], const posit32_t B[N][N], posit32_t C[N][N]) {
    for (int i = 0; i < N; i++) {
        for (int j = 0; j < N; j++) {
            posit32_t acc = POSIT32_ZERO;
            for (int k = 0; k < N; k++) {
                posit32_t prod = pmul(A[i][k], B[k][j]);
                acc = padd(acc, prod);
            }
            C[i][j] = acc;
        }
    }
}

/**
 * 4x4 Matrix Multiplication using IEEE-754 single-precision float.
 */
void matmul_float32(const float A[N][N], const float B[N][N], float C[N][N]) {
    for (int i = 0; i < N; i++) {
        for (int j = 0; j < N; j++) {
            float acc = 0.0f;
            for (int k = 0; k < N; k++) {
                acc += A[i][k] * B[k][j];
            }
            C[i][j] = acc;
        }
    }
}

int main(void) {
    /* Identity-like test matrices in Posit<32,3> */
    posit32_t A[N][N] = {
        {POSIT32_ONE,  POSIT32_TWO,  POSIT32_ZERO, POSIT32_ZERO},
        {POSIT32_ZERO, POSIT32_ONE,  POSIT32_TWO,  POSIT32_ZERO},
        {POSIT32_ZERO, POSIT32_ZERO, POSIT32_ONE,  POSIT32_TWO},
        {POSIT32_HALF, POSIT32_ZERO, POSIT32_ZERO, POSIT32_ONE}
    };
    posit32_t B[N][N] = {
        {POSIT32_TWO,  POSIT32_ZERO, POSIT32_ZERO, POSIT32_ZERO},
        {POSIT32_ZERO, POSIT32_TWO,  POSIT32_ZERO, POSIT32_ZERO},
        {POSIT32_ZERO, POSIT32_ZERO, POSIT32_TWO,  POSIT32_ZERO},
        {POSIT32_ZERO, POSIT32_ZERO, POSIT32_ZERO, POSIT32_TWO}
    };
    posit32_t C[N][N];

    matmul_posit32(A, B, C);

    /* Prevent dead-code elimination in bare-metal builds */
    volatile posit32_t check = C[0][0];
    (void)check;
    return 0;
}
