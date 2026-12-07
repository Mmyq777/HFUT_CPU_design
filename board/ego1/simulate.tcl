source [file join [file dirname [file normalize [info script]]] create_project.tcl]
set_property top tb_cpu_top [get_filesets sim_1]
launch_simulation -simset sim_1 -mode behavioral
close_sim
set_property top tb_ego1_top [get_filesets sim_1]
launch_simulation -simset sim_1 -mode behavioral
close_sim
