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
# SW5 = P3：新增的除法分区隔离开关（与 SW4 隔离乘法分区对称）
set_property PACKAGE_PIN P3 [get_ports {sw[5]}]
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

# -----------------------------------------------------------------------------
# 可重构区范围
#
# 第一条实现报了两条与 DFX 相关的严重问题：
#   [DRC HDPR-45] pblock 覆盖的 site 类型没全部列出（缺 RAMB18/RAMB36）
#   [Constraints 18-993] pblock 边界把左右互连瓦片列劈开了
#       -> 该列会被禁止布局，可能导致不可布线
#
# 按 Vivado 的建议做了两件事：
#   1. 设置 SNAPPING_MODE = ON，让 pblock 自动对齐到合法的 DFX 边界
#   2. 范围同时声明 SLICE / DSP / RAMB 三类资源，避免资源类型漏配
# -----------------------------------------------------------------------------
resize_pblock [get_pblocks pblock_mul] -add {SLICE_X36Y50:SLICE_X65Y99}
resize_pblock [get_pblocks pblock_mul] -add {DSP48_X1Y20:DSP48_X1Y39}
resize_pblock [get_pblocks pblock_mul] -add {RAMB18_X1Y20:RAMB18_X1Y39}
resize_pblock [get_pblocks pblock_mul] -add {RAMB36_X1Y10:RAMB36_X1Y19}

# =============================================================================
# DFX (dynamic function exchange) attributes for the multiplier partition
# -----------------------------------------------------------------------------
#   HD.RECONFIGURABLE  : marks u_cpu/u_mul as the reconfigurable partition
#   CONTAIN_ROUTING    : keeps the static routing out of the partition, which is
#                        what makes the configurations compatible
#   EXCLUDE_PLACEMENT  : static cells must never be placed inside the region
#   SNAPPING_MODE      : snaps the region to legal DFX boundaries so that the
#                        left/right interconnect tile columns are not split
# =============================================================================
set_property CONTAIN_ROUTING   true [get_pblocks pblock_mul]
set_property EXCLUDE_PLACEMENT true [get_pblocks pblock_mul]
set_property SNAPPING_MODE      ON  [get_pblocks pblock_mul]
set_property HD.RECONFIGURABLE true [get_cells u_cpu/u_mul]

# =============================================================================
# 第二个可重构分区：除法器 u_div
# -----------------------------------------------------------------------------
# 器件资源分布（xc7a35tcsg324-1 实测查询）：
#   SLICE : X0..X65 (66 列) × Y0..Y149
#   DSP48 : X0..X1  × Y0..Y59
#
#   pblock_mul 占右侧 X36..X65
#   pblock_div 用左侧 X0..X35，两者完全不重叠
#
# 注意：两个分区的矩形区域不能相交，否则 Vivado 报
#       [DRC HDPR-2] Reconfigurable pblocks overlap
# =============================================================================
create_pblock pblock_div
add_cells_to_pblock [get_pblocks pblock_div] [get_cells -quiet [list u_cpu/u_div]]

# 左侧 36 列 × 50 行，足够容纳 32 位试商除法器（约 1000~1500 LUT）
#
# 关于 [DRC HDPR-45]：
#   Vivado 要求 pblock 矩形跨过的所有 site 类型都列进范围。
#   但除法器是**纯组合/时序逻辑**，不需要 DSP 也不需要 BRAM，
#   而把 DSP/RAMB 也划进来会和 pblock_mul 的范围重叠，触发
#   [DRC HDPR-66] Reconfigurable Pblock must not overlap other pblocks。
#
#   因此这里的做法是：把矩形收缩到只覆盖 SLICE，让矩形本身不跨越
#   DSP 列和 BRAM 列，这样就不需要声明那些类型。
#   DSP48 在 X0..X1，BRAM 在 X1 —— 都落在 X0..X1 这两列。
#   把 SLICE 范围起点挪到 X2，即可完全避开它们。
resize_pblock [get_pblocks pblock_div] -add {SLICE_X2Y0:SLICE_X35Y49}

set_property CONTAIN_ROUTING   true [get_pblocks pblock_div]
set_property EXCLUDE_PLACEMENT true [get_pblocks pblock_div]
set_property SNAPPING_MODE      ON  [get_pblocks pblock_div]
set_property HD.RECONFIGURABLE true [get_cells u_cpu/u_div]
