`timescale 1ns / 1ps

module tb_soc_top;
    reg  clk;
    reg  resetn;
    wire trap;

    soc_top #(
        .FIRMWARE_HEX("build/matmul_bench.hex")
    ) dut (
        .clk(clk),
        .resetn(resetn),
        .trap(trap)
    );

    initial clk = 0;
    always #5 clk = ~clk;

    integer cycles = 0;
    initial begin
        resetn = 1'b0;
        repeat (5) @(posedge clk);
        resetn = 1'b1;

        while (!trap && cycles < 100000) begin
            @(posedge clk);
            cycles = cycles + 1;
        end

        if (trap) begin
            $display("\nSoC trapped (finished) after %0d cycles.", cycles);
        end else begin
            $display("\nSoC simulation timed out after %0d cycles.", cycles);
        end
        $finish;
    end

endmodule
