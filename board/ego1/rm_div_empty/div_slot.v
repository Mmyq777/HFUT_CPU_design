// =============================================================================
// div_slot.v - 空除法插槽（RP: u_div，RM: rm_div_empty）
// -----------------------------------------------------------------------------
// 第二个可重构分区 u_div 的"什么都没有"版本，作为默认 RM。
//
// 接口与 rm_div 的 div_slot 完全一致：
//   clk, rst, a, b, start, result, ready, present, busy
//
// 行为：
//   present = 0  → CPU 知道"除法功能不存在"
//   ready   = 0  → 永不返回结果，CPU 会停在 div 指令上一直等待
//
// 演示意义：
//   装 rm_div_empty 时，CPU 卡在 div 指令（PC 停在 div 那条）；
//   把 rm_div 在线装进去后，CPU 立刻继续执行。
//   同时乘法器分区 u_mul 完全不受影响，可以继续做乘法。
// =============================================================================
`timescale 1ns / 1ps

module div_slot (
    input  wire        clk,
    input  wire        rst,
    input  wire [31:0] a,
    input  wire [31:0] b,
    input  wire        start,
    output reg  [31:0] result,
    output reg         ready,
    output wire        present,
    output wire        busy
);

    assign present = 1'b0;      // 功能不存在
    assign busy    = 1'b0;      // 没有运算在进行

    always @(posedge clk) begin
        if (rst) begin
            result <= 32'd0;
            ready  <= 1'b0;
        end else begin
            result <= 32'd0;
            ready  <= 1'b0;     // 永远不会给出结果
        end
    end

endmodule