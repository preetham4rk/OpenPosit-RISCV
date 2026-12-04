// =============================================================================
// Module: posit32_mul
// Description: Combinational Posit<32,3> multiplier.
// =============================================================================
module posit32_mul (
    input  wire [31:0] a,
    input  wire [31:0] b,
    output wire [31:0] out
);
    wire        sa, sb, za, zb, na, nb;
    wire signed [8:0] scale_a, scale_b;
    wire [27:0] frac_a, frac_b;

    posit32_decode dec_a (
        .in(a), .sign(sa), .is_zero(za), .is_nar(na), .scale(scale_a), .frac(frac_a)
    );
    posit32_decode dec_b (
        .in(b), .sign(sb), .is_zero(zb), .is_nar(nb), .scale(scale_b), .frac(frac_b)
    );

    wire res_nar  = na | nb;
    wire res_zero = (za | zb) & ~res_nar;
    wire res_sign = sa ^ sb;

    // 28x28 unsigned multiplication -> 56-bit product
    // frac_a and frac_b have implicit 1 at bit 27, so product has implicit 1 at bit 54 or 55
    wire [55:0] prod = frac_a * frac_b;
    wire        norm_shift = prod[55];

    wire signed [8:0] res_scale = scale_a + scale_b + (norm_shift ? 9'sd1 : 9'sd0);
    wire [29:0] res_frac   = norm_shift ? prod[55:26] : prod[54:25];
    wire        res_sticky = norm_shift ? (|prod[25:0]) : (|prod[24:0]);

    posit32_encode enc (
        .sign(res_sign),
        .is_zero(res_zero),
        .is_nar(res_nar),
        .scale(res_scale),
        .frac(res_frac),
        .sticky(res_sticky),
        .out(out)
    );

endmodule
