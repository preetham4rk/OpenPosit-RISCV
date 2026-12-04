#!/usr/bin/env python3
"""
Golden reference model for Posit<32, 3> arithmetic.
Used to verify RTL simulation results and generate test vectors.
"""

N = 32
ES = 3
MASK32 = 0xFFFFFFFF
NAR = 0x80000000
ZERO = 0x00000000


def posit32_to_float(bits: int) -> float:
    bits &= MASK32
    if bits == ZERO:
        return 0.0
    if bits == NAR:
        return float("nan")

    sign = -1.0 if (bits & 0x80000000) else 1.0
    mag = ((~bits + 1) & 0x7FFFFFFF) if (bits & 0x80000000) else bits

    # Regime
    rc = (mag >> 30) & 1
    run = 0
    for i in range(30, -1, -1):
        if ((mag >> i) & 1) == rc:
            run += 1
        else:
            break

    k = (run - 1) if rc == 1 else -run
    rem_bits = 31 - (run + 1)
    if rem_bits <= 0:
        exp = 0
        frac = 1.0
    else:
        rem = mag & ((1 << rem_bits) - 1)
        if rem_bits >= ES:
            exp = rem >> (rem_bits - ES)
            frac_bits = rem_bits - ES
            frac = 1.0 + (rem & ((1 << frac_bits) - 1)) / (1 << frac_bits) if frac_bits > 0 else 1.0
        else:
            exp = rem << (ES - rem_bits)
            frac = 1.0

    scale = k * (1 << ES) + exp
    return sign * frac * (2.0 ** scale)


def float_to_posit32(val: float) -> int:
    import math
    if math.isnan(val) or math.isinf(val):
        return NAR
    if val == 0.0:
        return ZERO

    sign = 1 if val < 0 else 0
    v = abs(val)
    m, e = math.frexp(v)  # v = m * 2^e, m in [0.5, 1)
    # Normalize to [1, 2)
    m *= 2.0
    e -= 1

    k = e >> ES
    exp = e & ((1 << ES) - 1)

    if k >= 0:
        reg_bits = k + 2
        reg_val = ((1 << (k + 1)) - 1) << 1
    else:
        reg_bits = (-k) + 1
        reg_val = 1

    if reg_bits >= 31:
        mag = 0x7FFFFFFF if k >= 0 else 1
    else:
        frac_bits = 31 - reg_bits - ES
        frac_scaled = int(round((m - 1.0) * (1 << max(frac_bits, 0))))
        if frac_bits >= 0:
            mag = (reg_val << (ES + frac_bits)) | (exp << frac_bits) | frac_scaled
        else:
            mag = (reg_val << (ES + frac_bits)) | (exp >> (-frac_bits))
        mag &= 0x7FFFFFFF
        if mag == 0:
            mag = 1

    return ((~mag + 1) & MASK32) if sign else mag


def run_self_test() -> None:
    tests = [
        (0x00000000, 0.0),
        (0x40000000, 1.0),
        (0x48000000, 2.0),
        (0x38000000, 0.5),
        (0xC0000000, -1.0),
    ]
    for bits, expected in tests:
        got = posit32_to_float(bits)
        assert got == expected, f"Mismatch for 0x{bits:08X}: got {got}, expected {expected}"
        re_enc = float_to_posit32(expected)
        assert re_enc == bits, f"Re-encode mismatch for {expected}: got 0x{re_enc:08X}, expected 0x{bits:08X}"
    print("Posit<32,3> Python golden reference self-test PASSED.")


if __name__ == "__main__":
    run_self_test()
