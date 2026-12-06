`timescale 1ns / 1ps

module tb_posit32_coproc;
    reg         clk;
    reg         resetn;
    reg         pcpi_valid;
    reg  [31:0] pcpi_insn;
    reg  [31:0] pcpi_rs1;
    reg  [31:0] pcpi_rs2;
    wire        pcpi_wr;
    wire [31:0] pcpi_rd;
    wire        pcpi_wait;
    wire        pcpi_ready;

    posit32_coproc dut (
        .clk(clk),
        .resetn(resetn),
        .pcpi_valid(pcpi_valid),
        .pcpi_insn(pcpi_insn),
        .pcpi_rs1(pcpi_rs1),
        .pcpi_rs2(pcpi_rs2),
        .pcpi_wr(pcpi_wr),
        .pcpi_rd(pcpi_rd),
        .pcpi_wait(pcpi_wait),
        .pcpi_ready(pcpi_ready)
    );

    initial clk = 0;
    always #5 clk = ~clk;

    // Helper to encode custom-0 R-type instruction
    function [31:0] make_insn(input [6:0] funct7);
        make_insn = {funct7, 5'd2, 5'd1, 3'b000, 5'd3, 7'b0001011};
    endfunction

    integer errors = 0;

    task exec_op(
        input [6:0]  funct7,
        input [31:0] a,
        input [31:0] b,
        input [31:0] expected,
        input [8*16-1:0] name
    );
        begin
            @(negedge clk);
            pcpi_valid = 1'b1;
            pcpi_insn  = make_insn(funct7);
            pcpi_rs1   = a;
            pcpi_rs2   = b;
            @(posedge clk);
            #1;
            while (!pcpi_ready) begin
                @(posedge clk);
                #1;
            end
            if (!pcpi_wr) begin
                $display("FAIL [%0s]: pcpi_ready=%b pcpi_wr=%b", name, pcpi_ready, pcpi_wr);
                errors = errors + 1;
            end else if (pcpi_rd !== expected) begin
                $display("FAIL [%0s]: got 0x%08h, expected 0x%08h", name, pcpi_rd, expected);
                errors = errors + 1;
            end else begin
                $display("PASS [%0s]: 0x%08h", name, pcpi_rd);
            end
            pcpi_valid = 1'b0;
        end
    endtask

    localparam [31:0] P_ZERO = 32'h0000_0000;
    localparam [31:0] P_ONE  = 32'h4000_0000;
    localparam [31:0] P_TWO  = 32'h4400_0000;
    localparam [31:0] P_HALF = 32'h3C00_0000;
    localparam [31:0] P_NEG1 = 32'hC000_0000;
    localparam [31:0] P_NAR  = 32'h8000_0000;

    initial begin
        resetn     = 1'b0;
        pcpi_valid = 1'b0;
        pcpi_insn  = 32'd0;
        pcpi_rs1   = 32'd0;
        pcpi_rs2   = 32'd0;

        repeat (3) @(posedge clk);
        resetn = 1'b1;

        // 1.0 + 1.0 = 2.0
        exec_op(7'd0, P_ONE, P_ONE, P_TWO, "padd 1+1");
        // 2.0 - 1.0 = 1.0
        exec_op(7'd1, P_TWO, P_ONE, P_ONE, "psub 2-1");
        // 2.0 * 0.5 = 1.0
        exec_op(7'd2, P_TWO, P_HALF, P_ONE, "pmul 2*0.5");
        // 1.0 * -1.0 = -1.0
        exec_op(7'd2, P_ONE, P_NEG1, P_NEG1, "pmul 1*-1");
        // NaR propagation
        exec_op(7'd0, P_NAR, P_ONE, P_NAR, "padd NaR");
        // pmac: acc = 0 + (2.0 * 0.5) = 1.0
        exec_op(7'd3, P_TWO, P_HALF, P_ONE, "pmac 0+2*0.5");
        // pmac: acc = 1.0 + (1.0 * 1.0) = 2.0
        exec_op(7'd3, P_ONE, P_ONE, P_TWO, "pmac 1+1*1");

        if (errors == 0) begin
            $display("ALL TESTS PASSED!");
            $finish;
        end else begin
            $display("TESTS FAILED with %0d errors.", errors);
            $finish;
        end
    end

endmodule
