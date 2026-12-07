set board_dir [file dirname [file normalize [info script]]]
set repo_dir [file normalize [file join $board_dir ../..]]
set rtl_dir [file join $repo_dir addr_4bit addr_4bit.srcs sources_1 new]
set build_dir [file join $board_dir build]
if {[file exists [file join $build_dir ego1_cpu.xpr]]} {
    open_project [file join $build_dir ego1_cpu.xpr]
} else {
    create_project ego1_cpu $build_dir -part xc7a35tcsg324-1
    add_files [glob [file join $rtl_dir *.v]]
    add_files [file join $rtl_dir program.mem]
    add_files [file join $board_dir ego1_top.v] [file join $board_dir button_debounce.v]
    add_files -fileset constrs_1 [file join $board_dir ego1.xdc]
    add_files -fileset sim_1 [file join $board_dir tb_ego1_top.v]
    add_files -fileset sim_1 [file join $repo_dir addr_4bit addr_4bit.srcs sim_1 new tb_cpu_top.v]
    set_property top ego1_top [get_filesets sources_1]
    set_property top tb_ego1_top [get_filesets sim_1]
    set_property xsim.simulate.runtime all [get_filesets sim_1]
    update_compile_order -fileset sources_1
    update_compile_order -fileset sim_1
}
puts "EGO1 project ready: [file join $build_dir ego1_cpu.xpr]"
