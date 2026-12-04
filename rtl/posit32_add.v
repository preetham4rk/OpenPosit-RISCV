// =============================================================================
// Module: posit32_add
// Description: Combinational Posit<32,3> adder / subtractor.
// =============================================================================
module posit32_add (
    input  wire [31:0] a,
    input  wire [31:0] b,
    input  wire        sub,
    output wire [31:0] out
);
    wire        sa, sb_raw, za, zb, na, nb;
    wire signed [8:0] scale_a, scale_b;
    wire [27:0] frac_a, frac_b;

    posit32_decode dec_a (
        .in(a), .sign(sa), .is_zero(za), .is_nar(na), .scale(scale_a), .frac(frac_a)
    );
    posit32_decode dec_b (
        .in(b), .sign(sb_raw), .is_zero(zb), .is_nar(nb), .scale(scale_b), .frac(frac_b)
    );

    wire sb = sb_raw ^ sub;

    // Order operands so |large| >= |small|
    wire a_gt_b = (scale_a > scale_b) || ((scale_a == scale_b) && (frac_a >= frac_b));
    wire        s_lg     = a_gt_b ? sa : sb;
    wire        s_sm     = a_gt_b ? sb : sa;
    wire signed [8:0] sc_lg = a_gt_b ? scale_a : scale_b;
    wire signed [8:0] sc_sm = a_gt_b ? scale_b : scale_a;
    wire [27:0] fr_lg    = a_gt_b ? frac_a : frac_b;
    wire [27:0] fr_sm    = a_gt_b ? frac_b : frac_a;

    wire signed [8:0] diff_raw = sc_lg - sc_sm;
    wire [4:0] shift_amt = (diff_raw > 9'sd31) ? 5'd31 : diff_raw[4:0];

    // Extend to 31 bits (1.27 + 3 guard bits) for alignment
    wire [30:0] aligned_lg = {fr_lg, 3'b000};
    wire [30:0] aligned_sm = ({fr_sm, 3'b000}) >> shift_amt;

    wire eff_sub = s_lg ^ s_sm;
    wire [31:0] sum_raw = eff_sub ?
        ({1'b0, aligned_lg} - {1'b0, aligned_sm}) :
        ({1'b0, aligned_lg} + {1'b0, aligned_sm});

    // Normalize sum_raw
    reg [4:0] norm_lzc;
    integer i;
    always @(*) begin
        norm_lzc = 5'd31;
        for (i = 31; i >= 0; i = i - 1) begin
            if (sum_raw[i] && (norm_lzc == 5'd31)) begin
                norm_lzc = 5'd31 - i[4:0];
            end
        end
    end

    wire        sum_zero = (sum_raw == 32'd0);
    wire [31:0] sum_norm = sum_raw << norm_lzc;

    // Bit 31 is implicit 1; scale adjustment = 1 - norm_lzc
    wire signed [8:0] res_scale = sc_lg + 9'sd1 - $signed({4'b0, norm_lzc});
    wire [29:0]       res_frac  = sum_norm[31:2];
    wire              res_stick = |sum_norm[1:0];

    wire res_nar  = na | nb;
    wire res_zero = (za & zb & ~res_nar) | (sum_zero & ~res_nar);

    posit32_encode enc (
        .sign(s_lg),
        .is_zero(res_zero),
        .is_nar(res_nar),
        .scale(res_scale),
        .frac(res_frac),
        .sticky(res_stick),
        .out(out)
    );

endmodule
