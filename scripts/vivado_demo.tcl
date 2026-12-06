# Vivado Project & Synthesis Script for OpenPosit-RISCV (Arty A7-35T)
set part "xc7a35ticsg324-1L"
set top  "posit32_coproc"
set proj_dir "build/OpenPosit_RISCV"

create_project OpenPosit_RISCV $proj_dir -part $part -force

add_files [glob rtl/posit32_*.v]
add_files -fileset constrs_1 scripts/arty_a7.xdc
set_property top $top [current_fileset]

# Run Synthesis
launch_runs synth_1 -jobs 4
wait_on_run synth_1

open_run synth_1
report_utilization -file build/vivado_utilization.rpt
report_timing_summary -file build/vivado_timing.rpt

puts "OpenPosit-RISCV Vivado project created at $proj_dir/OpenPosit_RISCV.xpr"
