RTL_SRCS = rtl/posit32_decode.v \
           rtl/posit32_encode.v \
           rtl/posit32_mul.v \
           rtl/posit32_add.v \
           rtl/posit32_coproc.v

TB_SRC   = tb/tb_posit32_coproc.v

.PHONY: all sim soc verilator sw ref clean

all: sim

sim:
	@mkdir -p build
	iverilog -g2001 -Wall -o build/sim.vvp $(RTL_SRCS) $(TB_SRC)
	vvp build/sim.vvp

soc:
	@mkdir -p build
	iverilog -g2001 -o build/soc.vvp rtl/picorv32.v $(RTL_SRCS) rtl/soc_top.v tb/tb_soc_top.v
	vvp build/soc.vvp

verilator:
	verilator --cc --exe --build -Wall -Irtl $(RTL_SRCS) tb/sim_main.cpp --top-module posit32_coproc
	./obj_dir/Vposit32_coproc

sw:
	@mkdir -p build
	riscv32-unknown-elf-gcc -O2 -march=rv32i -mabi=ilp32 -Isw/include -c sw/benchmarks/matmul_bench.c -o build/matmul_bench.o

ref:
	python3 scripts/posit_ref.py

clean:
	rm -rf build obj_dir *.vvp *.vcd *.fst
