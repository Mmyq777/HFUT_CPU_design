# =============================================================================
# impl_two_rp.tcl - 主实现（config_1：两个分区都空）
# =============================================================================
set build "D:/CA/work_cpu/board/ego1/build"
set root  "D:/CA/work_cpu/board/ego1"
set outs  [open "$root/impl_two_rp_report.txt" w]
proc L {msg} {
    global outs
    puts $outs $msg
    puts $msg
    flush $outs
}

open_project "$build/ego1_cpu.xpr"

reset_run impl_1
launch_runs impl_1 -jobs 8 -to_step write_bitstream
wait_on_run impl_1
set st [get_property STATUS [get_runs impl_1]]
L "impl_1 : $st"
if {[string match -nocase "*error*" $st]} {
    L "IMPL_FAILED"
    close $outs
    exit
}

open_run impl_1
L "WNS = [get_property SLACK [get_timing_paths -delay_type max]]"
L "pblocks: [get_pblocks -quiet]"

L "IMPL_DONE"
close_project
close $outs
exit