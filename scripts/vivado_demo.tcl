# Vivado Batch Synthesis Script for OpenPosit-RISCV (Arty A7-35T)
set part "xc7a35ticsg324-1L"
set top  "posit32_coproc"

create_project -in_memory -part $part

read_verilog [glob rtl/*.v]

synth_design -top $top -part $part
opt_design
report_utilization -file build/vivado_utilization.rpt
report_timing_summary -file build/vivado_timing.rpt

puts "OpenPosit-RISCV Vivado synthesis complete."
