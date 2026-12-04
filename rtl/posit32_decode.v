// =============================================================================
// Module: posit32_decode
// Description: Decodes a 32-bit Posit<32,3> value into sign, special flags,
//              signed scale (k * 2^es + exp), and 28-bit significand (1.f).
// =============================================================================
module posit32_decode (
    input  wire [31:0] in,
    output wire        sign,
    output wire        is_zero,
    output wire        is_nar,
    output wire signed [8:0] scale,
    output wire [27:0] frac
);
    assign is_zero = (in == 32'h0000_0000);
    assign is_nar  = (in == 32'h8000_0000);
    assign sign    = in[31];

    // Two's complement magnitude for negative posits
    wire [30:0] mag = sign ? (~in[30:0] + 31'd1) : in[30:0];

    // Regime bit (first bit after sign)
    wire rc = mag[30];

    // Invert mag if rc == 1 so we always count leading zeros
    wire [30:0] lz_in = rc ? ~mag : mag;

    // Priority encoder for leading zero count (0..31)
    reg [4:0] lzc;
    integer i;
    always @(*) begin
        lzc = 5'd31;
        for (i = 30; i >= 0; i = i - 1) begin
            if (lz_in[i] && (lzc == 5'd31)) begin
                lzc = 5'd30 - i[4:0];
            end
        end
    end

    // Regime k: if rc == 1, k = lzc - 1; if rc == 0, k = -lzc
    wire signed [6:0] k = rc ? ($signed({2'b00, lzc}) - 7'sd1) : (-$signed({2'b00, lzc}));

    // Shift out the regime bits (lzc + 1 bits) to align exponent + fraction
    wire [30:0] shifted = mag << (lzc + 5'd1);

    // Top 3 bits are exponent (es = 3)
    wire [2:0] exp = shifted[30:28];

    // Remaining 28 bits: 1 implicit bit + 27 fraction bits
    assign frac = (is_zero || is_nar) ? 28'd0 : {1'b1, shifted[27:1]};

    // Total scale = k * 8 + exp
    assign scale = ($signed({k, 3'b000})) + $signed({6'b0, exp});

endmodule
