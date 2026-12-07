# EGo1 Type-C, manufacturer manual v2.2 sections 3 and 5.
# https://e-elements.readthedocs.io/zh/ego1_v2.2/EGo1.html
set_property PACKAGE_PIN P17 [get_ports clk_100mhz]
set_property IOSTANDARD LVCMOS33 [get_ports *]
set_property CFGBVS VCCO [current_design]
set_property CONFIG_VOLTAGE 3.3 [current_design]
create_clock -period 10.000 -name sys_clk [get_ports clk_100mhz]
# Keep in sync with ego1_top.CLOCK_HALF_PERIOD = 50.
create_generated_clock -name cpu_clk -source [get_ports clk_100mhz] -divide_by 100 [get_pins cpu_clk_buf/O]

set_property PACKAGE_PIN R11 [get_ports btn_step]
set_property PACKAGE_PIN R17 [get_ports btn_reset]
set_property PACKAGE_PIN R1 [get_ports {sw[0]}]
set_property PACKAGE_PIN N4 [get_ports {sw[1]}]
set_property PACKAGE_PIN M4 [get_ports {sw[2]}]
set_property PACKAGE_PIN R2 [get_ports {sw[3]}]
set_property PACKAGE_PIN P2 [get_ports {sw[4]}]
set_property PACKAGE_PIN K3 [get_ports {led[0]}]
set_property PACKAGE_PIN M1 [get_ports {led[1]}]
set_property PACKAGE_PIN L1 [get_ports {led[2]}]
set_property PACKAGE_PIN K6 [get_ports {led[3]}]
set_property PACKAGE_PIN J5 [get_ports {led[4]}]
set_property PACKAGE_PIN H5 [get_ports {led[5]}]
set_property PACKAGE_PIN H6 [get_ports {led[6]}]
set_property PACKAGE_PIN K1 [get_ports {led[7]}]
set_property PACKAGE_PIN K2 [get_ports {led[8]}]
set_property PACKAGE_PIN J2 [get_ports {led[9]}]
set_property PACKAGE_PIN J3 [get_ports {led[10]}]
set_property PACKAGE_PIN H4 [get_ports {led[11]}]
set_property PACKAGE_PIN J4 [get_ports {led[12]}]
set_property PACKAGE_PIN G3 [get_ports {led[13]}]
set_property PACKAGE_PIN G4 [get_ports {led[14]}]
set_property PACKAGE_PIN F6 [get_ports {led[15]}]

# Asynchronous human inputs end at the FIRST synchronizer stage only.
set_false_path -from [get_ports {btn_step btn_reset {sw[*]}}] -to [get_cells -hier -filter {NAME =~ *input_meta_reg*}]
# LEDs are human-observed outputs, with no external capture clock.
set_false_path -to [get_ports {led[*]}]

create_pblock pblock_mul
add_cells_to_pblock [get_pblocks pblock_mul] [get_cells -quiet [list u_cpu/u_mul]]
resize_pblock [get_pblocks pblock_mul] -add {SLICE_X36Y50:SLICE_X65Y99}
resize_pblock [get_pblocks pblock_mul] -add {DSP48_X1Y20:DSP48_X1Y39}
