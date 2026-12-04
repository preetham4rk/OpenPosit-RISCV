// =============================================================================
// Module: posit32_encode
// Description: Encodes sign, special flags, signed scale, and 30-bit significand
//              (1.f + guard/round/sticky) into a 32-bit Posit<32,3> with RNE.
// =============================================================================
module posit32_encode (
    input  wire        sign,
    input  wire        is_zero,
    input  wire        is_nar,
    input  wire signed [8:0] scale,
    input  wire [29:0] frac, // Bit 29 is implicit 1, [28:2] frac, [1:0] G/R
    input  wire        sticky,
    output reg  [31:0] out
);
    // Split scale into k (regime) and exp (3 bits)
    // scale = k * 8 + exp, with exp in 0..7
    wire signed [5:0] k   = scale[8:3];
    wire [2:0]        exp = scale[2:0];

    // Regime encoding:
    // If k >= 0: (k + 1) ones followed by a 0
    // If k <  0: (-k) zeros followed by a 1
    wire rc = ~k[5];
    wire [5:0] reg_len = rc ? (k[5:0] + 6'd2) : ((~k[5:0] + 6'd1) + 6'd1);

    // Construct unshifted payload: [regime_terminator, exp(3), frac(27), G, R]
    // For rc=1: regime is 111...10 (reg_len bits), so we start with 32'hFFFF_FFFE
    // For rc=0: regime is 000...01 (reg_len bits), so we start with 32'h0000_0001
    wire [63:0] base_reg = rc ? {32'hFFFF_FFFF, 32'd0} : 64'd0;
    wire [31:0] payload  = {~rc, exp, frac[28:1]}; // 1 + 3 + 28 = 32 bits

    // Shift payload right by (reg_len - 1) to place after regime
    wire [63:0] combined = rc ?
        (({32'hFFFF_FFFF, 32'd0} >> (reg_len - 6'd1)) | ({32'd0, payload} << (6'd32 - reg_len))) :
        ({32'd0, payload} << (6'd32 - reg_len));

    wire [30:0] mag_raw = combined[62:32];
    wire        guard   = combined[31];
    wire        round_b = combined[30];
    wire        stick_b = (|combined[29:0]) | sticky | frac[0];

    // Round-to-Nearest-Even (RNE)
    wire round_up = guard & (round_b | stick_b | mag_raw[0]);
    wire [30:0] mag_rounded = mag_raw + {30'd0, round_up};

    // Clamp to maxpos (31'h7FFF_FFFF) / minpos (31'd1) if non-zero
    wire [30:0] mag_final = (mag_rounded == 31'd0 && !is_zero) ? 31'd1 : mag_rounded;

    always @(*) begin
        if (is_nar) begin
            out = 32'h8000_0000;
        end else if (is_zero) begin
            out = 32'h0000_0000;
        end else begin
            out = sign ? {1'b1, (~mag_final + 31'd1)} : {1'b0, mag_final};
        end
    end

endmodule
