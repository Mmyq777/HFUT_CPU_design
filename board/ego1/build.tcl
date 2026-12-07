source [file join [file dirname [file normalize [info script]]] create_project.tcl]
if {[get_property PROGRESS [get_runs synth_1]] ne "100%" || [get_property NEEDS_REFRESH [get_runs synth_1]]} {
    reset_run synth_1
}
launch_runs synth_1 -jobs 4
wait_on_run synth_1
if {[get_property PROGRESS [get_runs synth_1]] ne "100%"} {error "Synthesis failed"}
launch_runs impl_1 -to_step write_bitstream -jobs 4
wait_on_run impl_1
if {[get_property PROGRESS [get_runs impl_1]] ne "100%"} {error "Implementation failed"}
open_run impl_1
report_timing_summary -file [file join $board_dir timing_summary.rpt]
report_utilization -file [file join $board_dir utilization.rpt]
report_drc -file [file join $board_dir drc.rpt]
set failing_paths [get_timing_paths -quiet -slack_lesser_than 0 -max_paths 1]
if {[llength $failing_paths]} {error "Timing failed; inspect timing_summary.rpt before programming"}
set failing_hold [get_timing_paths -quiet -delay_type min -slack_lesser_than 0 -max_paths 1]
if {[llength $failing_hold]} {error "Hold timing failed; inspect timing_summary.rpt before programming"}
puts "BITSTREAM: [file join $build_dir ego1_cpu.runs impl_1 ego1_top.bit]"
