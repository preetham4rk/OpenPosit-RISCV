#include "Vposit32_coproc.h"
#include "verilated.h"
#include <iostream>

int main(int argc, char** argv) {
    Verilated::commandArgs(argc, argv);
    Vposit32_coproc* top = new Vposit32_coproc;

    top->clk = 0;
    top->resetn = 0;
    top->pcpi_valid = 0;
    top->eval();

    for (int i = 0; i < 4; i++) {
        top->clk = !top->clk;
        top->eval();
    }
    top->resetn = 1;

    // Test pmul(2.0, 0.5) -> 1.0 (0x40000000)
    top->pcpi_valid = 1;
    top->pcpi_insn  = (2 << 25) | (0 << 12) | 0x0B; // pmul
    top->pcpi_rs1   = 0x44000000; // 2.0
    top->pcpi_rs2   = 0x3C000000; // 0.5

    top->clk = 1; top->eval();
    top->clk = 0; top->eval();

    std::cout << "Verilator pmul(2.0, 0.5) = 0x" << std::hex << top->pcpi_rd << std::endl;

    delete top;
    return 0;
}
