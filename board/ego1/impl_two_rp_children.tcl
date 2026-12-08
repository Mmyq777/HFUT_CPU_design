# =============================================================================
# impl_two_rp_children.tcl - 三个子实现
# -----------------------------------------------------------------------------
#   child_1_impl_1 : config_2  mul=rm_mul      div=rm_div_empty
#   child_2_impl_1 : config_3  mul=rm_empty    div=rm_div
#   child_3_impl_1 : config_4  mul=rm_mul      div=rm_div
# =============================================================================
set build "D:/CA/work_cpu/board/ego1/build"
set root  "D:/CA/work_cpu/board/ego1"
set outs  [open "$root/impl_children2_report.txt" w]
proc L {msg} {
    global outs
    puts $outs $msg
    puts $msg
    flush $outs
}

open_project "$build/ego1_cpu.xpr"

foreach {r cfg} {child_1_impl_1 config_2 child_2_impl_1 config_3 child_3_impl_1 config_4} {
    if {[llength [get_runs -quiet $r]]} {
        catch { delete_run -quiet $r }
        L "removed old $r"
    }
    create_run -name $r -parent_run impl_1 -pr_config $cfg \
        -flow {Vivado Implementation 2025}
    L "created $r -> $cfg"
}

foreach {r cfg} {child_1_impl_1 config_2 child_2_impl_1 config_3 child_3_impl_1 config_4} {
    L "=== $r ($cfg) ==="
    reset_run $r
    launch_runs $r -jobs 8 -to_step write_bitstream
    wait_on_run $r
    set st [get_property STATUS [get_runs $r]]
    L [format "  %-18s %s" $r $st]
    if {[string match -nocase "*error*" $st]} {
        L "FAILED $r"
    } else {
        open_run $r
        L "  WNS = [get_property SLACK [get_timing_paths -delay_type max]]"
    }
}

L "CHILDREN_DONE"
close_project
close $outs
exit