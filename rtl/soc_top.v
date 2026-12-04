// =============================================================================
// Module: soc_top
// Description: Minimal RISC-V SoC integrating PicoRV32 + posit32_coproc + BRAM
//              + memory-mapped simulation UART (0x1000_0000).
// =============================================================================
module soc_top #(
    parameter FIRMWARE_HEX = "build/matmul_bench.hex",
    parameter MEM_WORDS    = 4096 // 16 KB
) (
    input  wire clk,
    input  wire resetn,
    output wire trap
);
    wire        mem_valid;
    wire        mem_instr;
    reg         mem_ready;
    wire [31:0] mem_addr;
    wire [31:0] mem_wdata;
    wire [3:0]  mem_wstrb;
    reg  [31:0] mem_rdata;

    // PCPI wires
    wire        pcpi_valid;
    wire [31:0] pcpi_insn;
    wire [31:0] pcpi_rs1;
    wire [31:0] pcpi_rs2;
    wire        pcpi_wr;
    wire [31:0] pcpi_rd;
    wire        pcpi_wait;
    wire        pcpi_ready;

    picorv32 #(
        .ENABLE_PCPI(1),
        .ENABLE_MUL(1),
        .ENABLE_DIV(0),
        .ENABLE_IRQ(0),
        .ENABLE_TRACE(0)
    ) u_cpu (
        .clk        (clk),
        .resetn     (resetn),
        .trap       (trap),
        .mem_valid  (mem_valid),
        .mem_instr  (mem_instr),
        .mem_ready  (mem_ready),
        .mem_addr   (mem_addr),
        .mem_wdata  (mem_wdata),
        .mem_wstrb  (mem_wstrb),
        .mem_rdata  (mem_rdata),
        .pcpi_valid (pcpi_valid),
        .pcpi_insn  (pcpi_insn),
        .pcpi_rs1   (pcpi_rs1),
        .pcpi_rs2   (pcpi_rs2),
        .pcpi_wr    (pcpi_wr),
        .pcpi_rd    (pcpi_rd),
        .pcpi_wait  (pcpi_wait),
        .pcpi_ready (pcpi_ready)
    );

    posit32_coproc u_coproc (
        .clk        (clk),
        .resetn     (resetn),
        .pcpi_valid (pcpi_valid),
        .pcpi_insn  (pcpi_insn),
        .pcpi_rs1   (pcpi_rs1),
        .pcpi_rs2   (pcpi_rs2),
        .pcpi_wr    (pcpi_wr),
        .pcpi_rd    (pcpi_rd),
        .pcpi_wait  (pcpi_wait),
        .pcpi_ready (pcpi_ready)
    );

    // 16 KB Block RAM
    reg [31:0] memory [0:MEM_WORDS-1];
    initial begin
        if (FIRMWARE_HEX != "") begin
            $readmemh(FIRMWARE_HEX, memory);
        end
    end

    wire is_uart = (mem_addr == 32'h1000_0000);
    wire [$clog2(MEM_WORDS)-1:0] word_addr = mem_addr[$clog2(MEM_WORDS)+1:2];

    always @(posedge clk) begin
        mem_ready <= 1'b0;
        if (resetn && mem_valid && !mem_ready) begin
            mem_ready <= 1'b1;
            if (is_uart) begin
                if (mem_wstrb[0]) begin
                    $write("%c", mem_wdata[7:0]);
                end
                mem_rdata <= 32'd0;
            end else begin
                mem_rdata <= memory[word_addr];
                if (mem_wstrb[0]) memory[word_addr][7:0]   <= mem_wdata[7:0];
                if (mem_wstrb[1]) memory[word_addr][15:8]  <= mem_wdata[15:8];
                if (mem_wstrb[2]) memory[word_addr][23:16] <= mem_wdata[23:16];
                if (mem_wstrb[3]) memory[word_addr][31:24] <= mem_wdata[31:24];
            end
        end
    end

endmodule
