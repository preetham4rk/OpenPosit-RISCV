# 50 MHz System Clock Constraint (Arty A7-35T, standard for PicoRV32)
create_clock -period 20.000 -name sys_clk -waveform {0.000 10.000} [get_ports clk]
