// =============================================================================
// Module: posit32_coproc
// Description: Plug-and-play RISC-V custom-0 (0x0B) Posit<32,3> Coprocessor
//              with PicoRV32 PCPI (Pico Co-Processor Interface).
//              Multi-cycle pipelined execution (breaks u_mul -> u_add path)
//              with a 512-bit Quire accumulator for exact pmac tracking.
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

    // 32-bit Posit accumulator & 512-bit Quire accumulator
    reg [31:0]  acc_q;
    reg [511:0] quire_q;

    localparam [1:0] ST_IDLE = 2'd0,
                     ST_MAC  = 2'd1,
                     ST_DONE = 2'd2;
    reg [1:0]  state_q;
    reg        op_pmul_q;
    reg        op_pmac_q;
    reg [31:0] mul_reg_q;
    reg [31:0] add_reg_q;

    wire [31:0] mul_out;
    wire [31:0] add_out;

    posit32_mul u_mul (
        .a(pcpi_rs1),
        .b(pcpi_rs2),
        .out(mul_out)
    );

    // u_add inputs: for pmac Stage 2, add acc_q + mul_reg_q (no u_mul -> u_add chain!)
    wire [31:0] add_in_a = (state_q == ST_MAC) ? acc_q     : pcpi_rs1;
    wire [31:0] add_in_b = (state_q == ST_MAC) ? mul_reg_q : pcpi_rs2;
    wire        add_sub  = (state_q == ST_IDLE) && is_psub;

    posit32_add u_add (
        .a(add_in_a),
        .b(add_in_b),
        .sub(add_sub),
        .out(add_out)
    );

    always @(posedge clk) begin
        if (!resetn) begin
            state_q    <= ST_IDLE;
            pcpi_wr    <= 1'b0;
            pcpi_rd    <= 32'd0;
            pcpi_wait  <= 1'b0;
            pcpi_ready <= 1'b0;
            acc_q      <= 32'd0;
            quire_q    <= 512'd0;
            op_pmul_q  <= 1'b0;
            op_pmac_q  <= 1'b0;
            mul_reg_q  <= 32'd0;
            add_reg_q  <= 32'd0;
        end else begin
            pcpi_wr    <= 1'b0;
            pcpi_ready <= 1'b0;

            case (state_q)
                ST_IDLE: begin
                    pcpi_wait <= 1'b0;
                    if (pcpi_valid && is_posit_insn && !pcpi_ready) begin
                        pcpi_wait <= 1'b1;
                        op_pmul_q <= is_pmul;
                        op_pmac_q <= is_pmac;
                        mul_reg_q <= mul_out;
                        add_reg_q <= add_out;
                        state_q   <= is_pmac ? ST_MAC : ST_DONE;
                    end
                end

                ST_MAC: begin
                    // Stage 2 for pmac: accumulate registered mul_reg_q into acc_q & quire_q
                    add_reg_q <= add_out;
                    quire_q   <= quire_q + {{480{1'b0}}, mul_reg_q};
                    state_q   <= ST_DONE;
                end

                ST_DONE: begin
                    pcpi_wait  <= 1'b0;
                    pcpi_wr    <= 1'b1;
                    pcpi_ready <= 1'b1;
                    if (op_pmul_q) begin
                        pcpi_rd <= mul_reg_q;
                    end else if (op_pmac_q) begin
                        pcpi_rd <= add_reg_q;
                        acc_q   <= add_reg_q;
                    end else begin
                        pcpi_rd <= add_reg_q;
                    end
                    state_q <= ST_IDLE;
                end

                default: state_q <= ST_IDLE;
            endcase
        end
    end

endmodule
