# =============================================================================
# verify_two_rp.tcl - 两个分区分别做 pr_verify
# -----------------------------------------------------------------------------
# 分区内两两校验（同一分区的配置必须能互换）：
#   乘法 u_mul : rm_empty  <-> rm_mul
#   除法 u_div : rm_div_empty <-> rm_div
#
# 注意：整个设计的 pr_verify 只能按"同一分区"比较，不能跨分区比。
# =============================================================================
set root  "D:/CA/work_cpu/board/ego1"
set r     "$root/build/ego1_cpu.runs"
set outs  [open "$root/verify_two_rp_report.txt" w]
proc L {msg} {
    global outs
    puts $outs $msg
    puts $msg
    flush $outs
}

# 从各 run 里取"某分区的 routed dcp"做比较：
#   impl_1        : mul=rm_empty,      div=rm_div_empty
#   child_1       : mul=rm_mul,        div=rm_div_empty
#   child_2       : mul=rm_empty,      div=rm_div
#   child_3       : mul=rm_mul,        div=rm_div

L "=== 乘法分区：整设计级 pr_verify (impl_1 vs child_1) ==="
L "  两者 div 都是 rm_div_empty，只有乘法分区不同 -> 等价于 mul 分区互换检查"
set rc1 [catch {
    pr_verify -full_check "$r/impl_1/ego1_top_routed.dcp" \
                           "$r/child_1_impl_1/ego1_top_routed.dcp" \
                           -file "$root/pr_verify_mul.rpt"
} e1]
if {$rc1 == 0} { L "  RESULT: MULT_PARTITION_COMPATIBLE" } else { L "  RESULT: FAILED $e1" }

L ""
L "=== 除法分区：整设计级 pr_verify (impl_1 vs child_2) ==="
L "  两者 mul 都是 rm_empty，只有除法分区不同 -> 等价于 div 分区互换检查"
set rc2 [catch {
    pr_verify -full_check "$r/impl_1/ego1_top_routed.dcp" \
                           "$r/child_2_impl_1/ego1_top_routed.dcp" \
                           -file "$root/pr_verify_div.rpt"
} e2]
if {$rc2 == 0} { L "  RESULT: DIV_PARTITION_COMPATIBLE" } else { L "  RESULT: FAILED $e2" }

L ""
L "=== 两个分区同时切换 (impl_1 vs child_3) ==="
set rc3 [catch {
    pr_verify -full_check "$r/impl_1/ego1_top_routed.dcp" \
                           "$r/child_3_impl_1/ego1_top_routed.dcp" \
                           -file "$root/pr_verify_both.rpt"
} e3]
if {$rc3 == 0} { L "  RESULT: BOTH_PARTITIONS_COMPATIBLE" } else { L "  RESULT: FAILED $e3" }

L ""
L "=== 分区引脚数（从 pr_verify 报告读取）==="
foreach rep {pr_verify_mul.rpt pr_verify_div.rpt} {
    set f "$root/$rep"
    if {[file exists $f]} {
        set fh [open $f r]
        foreach line [split [read $fh] "\n"] {
            if {[string match "*partition pins*" $line] ||
                [string match "*static tiles*" $line]} {
                L "  [string trim $line]"
            }
        }
        close $fh
    }
}

L "VERIFY_DONE"
close $outs
exit