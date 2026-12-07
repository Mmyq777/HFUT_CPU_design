# build_two_rp.tcl - 综合四个 RM + 静态区
set build "D:/CA/work_cpu/board/ego1/build"
set root  "D:/CA/work_cpu/board/ego1"
set outs  [open "$root/build_two_rp_report.txt" w]
proc L {msg} {
    global outs
    puts $outs $msg
    puts $msg
    flush $outs
}

open_project "$build/ego1_cpu.xpr"

foreach r {rm_empty_synth_1 rm_mul_synth_1 rm_div_empty_synth_1 rm_div_synth_1 synth_1} {
    if {[llength [get_runs -quiet $r]] == 0} {
        L "MISSING RUN $r"
        continue
    }
    reset_run $r
    launch_runs $r -jobs 8
    wait_on_run $r
    set st [get_property STATUS [get_runs $r]]
    L [format "%-24s %s" $r $st]
    if {[string match -nocase "*error*" $st]} {
        L "SYNTH_FAILED at $r"
        close $outs
        exit
    }
}

L "ALL_SYNTH_DONE"
close_project
close $outs
exit