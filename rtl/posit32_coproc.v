// =============================================================================
// Module: posit32_coproc
// Description: Plug-and-play RISC-V custom-0 (0x0B) Posit<32,3> Coprocessor
//              with PicoRV32 PCPI (Pico Co-Processor Interface).
//              2-stage pipelined execution using pcpi_wait for higher Fmax.
//
// Instructions (opcode = 7'b0001011, funct3 = 3'b000):
//   funct7 = 7'b0000000 : padd rd, rs1, rs2
//   funct7 = 7'b0000001 : psub rd, rs1, rs2
//   funct7 = 7'b0000010 : pmul rd, rs1, rs2
//   funct7 = 7'b0000011 : pmac rd, rs1, rs2  (acc += rs1 * rs2; rd = acc)
// =============================================================================
module posit32_coproc (
    input  wire        clk,
    input  wire        resetn,

    // PicoRV32 PCPI Interface
    input  wire        pcpi_valid,
    input  wire [31:0] pcpi_insn,
    input  wire [31:0] pcpi_rs1,
    input  wire [31:0] pcpi_rs2,
    output reg         pcpi_wr,
    output reg  [31:0] pcpi_rd,
    output reg         pcpi_wait,
    output reg         pcpi_ready
);
    wire [6:0] opcode = pcpi_insn[6:0];
    wire [2:0] funct3 = pcpi_insn[14:12];
    wire [6:0] funct7 = pcpi_insn[31:25];

    wire is_custom0 = (opcode == 7'b0001011) && (funct3 == 3'b000);
    wire is_padd    = is_custom0 && (funct7 == 7'b0000000);
    wire is_psub    = is_custom0 && (funct7 == 7'b0000001);
    wire is_pmul    = is_custom0 && (funct7 == 7'b0000010);
    wire is_pmac    = is_custom0 && (funct7 == 7'b0000011);
    wire is_posit_insn = is_padd | is_psub | is_pmul | is_pmac;

    // Internal accumulator for pmac
    reg [31:0] acc_q;

    // Pipeline stage 1 registers
    reg        stage1_valid;
    reg        stage1_pmul;
    reg        stage1_pmac;
    reg [31:0] stage1_mul_q;
    reg [31:0] stage1_add_q;

    wire [31:0] mul_out;
    wire [31:0] add_out;

    posit32_mul u_mul (
        .a(pcpi_rs1),
        .b(pcpi_rs2),
        .out(mul_out)
    );

    // For pmac, add acc_q + mul_out; otherwise add/sub pcpi_rs1 +/- pcpi_rs2
    wire [31:0] add_in_a = is_pmac ? acc_q   : pcpi_rs1;
    wire [31:0] add_in_b = is_pmac ? mul_out : pcpi_rs2;
    wire        add_sub  = is_psub;

    posit32_add u_add (
        .a(add_in_a),
        .b(add_in_b),
        .sub(add_sub),
        .out(add_out)
    );

    always @(posedge clk) begin
        if (!resetn) begin
            pcpi_wr      <= 1'b0;
            pcpi_rd      <= 32'd0;
            pcpi_wait    <= 1'b0;
            pcpi_ready   <= 1'b0;
            acc_q        <= 32'd0;
            stage1_valid <= 1'b0;
            stage1_pmul  <= 1'b0;
            stage1_pmac  <= 1'b0;
            stage1_mul_q <= 32'd0;
            stage1_add_q <= 32'd0;
        end else begin
            pcpi_wr    <= 1'b0;
            pcpi_ready <= 1'b0;

            if (pcpi_valid && is_posit_insn && !stage1_valid && !pcpi_ready) begin
                // Stage 1: Latch ALU outputs and assert pcpi_wait
                stage1_valid <= 1'b1;
                stage1_pmul  <= is_pmul;
                stage1_pmac  <= is_pmac;
                stage1_mul_q <= mul_out;
                stage1_add_q <= add_out;
                pcpi_wait    <= 1'b1;
            end else if (stage1_valid) begin
                // Stage 2: Drive pcpi_rd & pcpi_ready
                stage1_valid <= 1'b0;
                pcpi_wait    <= 1'b0;
                pcpi_wr      <= 1'b1;
                pcpi_ready   <= 1'b1;
                if (stage1_pmul) begin
                    pcpi_rd <= stage1_mul_q;
                end else if (stage1_pmac) begin
                    pcpi_rd <= stage1_add_q;
                    acc_q   <= stage1_add_q;
                end else begin
                    pcpi_rd <= stage1_add_q;
                end
            end else begin
                pcpi_wait <= 1'b0;
            end
        end
    end

endmodule
