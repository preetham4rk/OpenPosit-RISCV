#ifndef POSIT32_H
#define POSIT32_H

#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

/**
 * Posit<32, 3> type represented as a 32-bit unsigned integer.
 */
typedef uint32_t posit32_t;

#define POSIT32_ZERO ((posit32_t)0x00000000U)
#define POSIT32_NAR  ((posit32_t)0x80000000U)
#define POSIT32_ONE  ((posit32_t)0x40000000U)
#define POSIT32_TWO  ((posit32_t)0x48000000U)
#define POSIT32_HALF ((posit32_t)0x38000000U)

#if defined(__riscv) && !defined(POSIT32_SOFT)

/**
 * Hardware-accelerated Posit<32,3> addition via RISC-V custom-0 (funct7 = 0).
 */
static inline posit32_t padd(posit32_t a, posit32_t b) {
    posit32_t res;
    __asm__ volatile (
        ".insn r 0x0b, 0, 0, %0, %1, %2"
        : "=r"(res)
        : "r"(a), "r"(b)
    );
    return res;
}

/**
 * Hardware-accelerated Posit<32,3> subtraction via RISC-V custom-0 (funct7 = 1).
 */
static inline posit32_t psub(posit32_t a, posit32_t b) {
    posit32_t res;
    __asm__ volatile (
        ".insn r 0x0b, 0, 1, %0, %1, %2"
        : "=r"(res)
        : "r"(a), "r"(b)
    );
    return res;
}

/**
 * Hardware-accelerated Posit<32,3> multiplication via RISC-V custom-0 (funct7 = 2).
 */
static inline posit32_t pmul(posit32_t a, posit32_t b) {
    posit32_t res;
    __asm__ volatile (
        ".insn r 0x0b, 0, 2, %0, %1, %2"
        : "=r"(res)
        : "r"(a), "r"(b)
    );
    return res;
}

/**
 * Hardware-accelerated Posit<32,3> multiply-accumulate via RISC-V custom-0 (funct7 = 3).
 * Accumulates (a * b) into the coprocessor's internal accumulator and returns the new accumulator.
 */
static inline posit32_t pmac(posit32_t a, posit32_t b) {
    posit32_t res;
    __asm__ volatile (
        ".insn r 0x0b, 0, 3, %0, %1, %2"
        : "=r"(res)
        : "r"(a), "r"(b)
    );
    return res;
}

#else
/* Software stub declarations when compiling outside RISC-V or with -DPOSIT32_SOFT */
posit32_t padd(posit32_t a, posit32_t b);
posit32_t psub(posit32_t a, posit32_t b);
posit32_t pmul(posit32_t a, posit32_t b);
posit32_t pmac(posit32_t a, posit32_t b);
#endif

#ifdef __cplusplus
}
#endif

#endif /* POSIT32_H */
