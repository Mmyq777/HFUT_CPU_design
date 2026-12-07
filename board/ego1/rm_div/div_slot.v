// =============================================================================
// div_slot.v - 除法器可重构模块（RP: u_div，RM: rm_div）
// -----------------------------------------------------------------------------
// 这是**第二个**可重构分区，与乘法器分区 u_mul 完全独立。
//
// 为什么接口和乘法器不一样：
//   u_mul 的分区接口是 4 端口（a, b, result, present），组合乘法刚好够用。
//   u_div 要做 32 拍的多周期除法，必须有时钟和握手信号，所以单独定义：
//
//     clk      : 分区时钟
//     rst      : 同步复位，高有效
//     a, b     : 被除数 / 除数
//     start    : 单拍启动脉冲
//     result   : 商 a/b（ready 有效时才可信）
//     ready    : 结果有效，单拍脉冲
//     present  : 1 = 除法器可用
//     busy     : 正在运算
//
// 两个分区各自独立，接口不同互不影响。
//
// 算法：恢复余数法（restoring division），每拍处理一位
//   1. 余数左移一位，移入被除数最高位
//   2. 余数 >= 除数则相减，商该位记 1；否则记 0
//   3. 被除数左移一位
//   32 拍后得到 32 位商
//
// 时序：start 那一拍进入 S_CALC，随后每拍处理一位，约 33 拍后给出 ready。
//       在 1 MHz CPU 下约 33 µs，CPU 原地等待。
//
// 边界：除数为 0 → 商给 0xFFFFFFFF 并立即 ready，避免 CPU 永久卡死。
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

    assign present = 1'b1;

    localparam [1:0] S_IDLE = 2'd0,
                     S_CALC = 2'd1,
                     S_DONE = 2'd2;

    reg [1:0]  st;
    reg [5:0]  cnt;
    reg [31:0] dividend;
    reg [31:0] divisor;
    reg [32:0] rem;
    reg [31:0] quot;

    assign busy = (st == S_CALC);

    // 本拍左移后的余数，以及是否够减
    wire [32:0] rem_shift = {rem[31:0], dividend[31]};
    wire        ge        = (rem_shift >= {1'b0, divisor});
    wire [32:0] rem_next  = ge ? (rem_shift - {1'b0, divisor}) : rem_shift;

    always @(posedge clk) begin
        if (rst) begin
            st       <= S_IDLE;
            cnt      <= 6'd0;
            dividend <= 32'd0;
            divisor  <= 32'd0;
            rem      <= 33'd0;
            quot     <= 32'd0;
            result   <= 32'd0;
            ready    <= 1'b0;
        end else begin
            ready <= 1'b0;              // 单拍脉冲

            case (st)
                S_IDLE: begin
                    if (start) begin
                        if (b == 32'd0) begin
                            // 除零保护
                            result <= 32'hFFFF_FFFF;
                            ready  <= 1'b1;
                            st     <= S_DONE;
                        end else begin
                            dividend <= a;
                            divisor  <= b;
                            rem      <= 33'd0;
                            quot     <= 32'd0;
                            cnt      <= 6'd0;
                            st       <= S_CALC;
                        end
                    end
                end

                S_CALC: begin
                    rem      <= rem_next;
                    quot     <= {quot[30:0], ge};
                    dividend <= {dividend[30:0], 1'b0};

                    if (cnt == 6'd31) begin
                        result <= {quot[30:0], ge};
                        ready  <= 1'b1;
                        st     <= S_DONE;
                    end else begin
                        cnt <= cnt + 6'd1;
                    end
                end

                S_DONE: begin
                    st <= S_IDLE;
                end

                default: st <= S_IDLE;
            endcase
        end
    end

endmodule