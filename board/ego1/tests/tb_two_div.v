`timescale 1ns / 1ps
// =============================================================================
// tb_two_div.v - 验证两条连续的 div 指令
// -----------------------------------------------------------------------------
// 程序：
//   0x00 addiu $1,$0,200   -> r1 = 200
//   0x04 addiu $2,$0,7     -> r2 = 7
//   0x08 addiu $3,$0,45    -> r3 = 45
//   0x0C div   $4,$1,$2    -> r4 = 28   div #1
//   0x10 div   $5,$3,$2    -> r5 = 6    div #2（紧挨着）
//   0x14 j     0x14
//
// 关键验证点：
//   div_done 标志必须在 PC 走过第一条 div 后正确清零，
//   否则第二条 div 永远发不出 start。
// =============================================================================

module tb_two_div;

    reg clk = 0;
    reg rst = 1;
    always #5 clk = ~clk;

    wire [31:0] pc, instruction;
    cpu_top dut (
        .clk(clk), .rst(rst),
        .mul_isolate(1'b0), .div_isolate(1'b0),
        .cpu_ce(1'b1),
        .debug_pc(pc), .debug_instruction(instruction),
        .debug_reg_we(), .debug_reg_addr(), .debug_reg_data()
    );

    wire [31:0] r1 = dut.u_regfile.regs[1];
    wire [31:0] r2 = dut.u_regfile.regs[2];
    wire [31:0] r3 = dut.u_regfile.regs[3];
    wire [31:0] r4 = dut.u_regfile.regs[4];
    wire [31:0] r5 = dut.u_regfile.regs[5];

    integer err = 0;
    integer div_start_cnt = 0;

    // 统计 div_start 的脉冲次数，应该正好 2 次
    reg div_start_d = 0;
    always @(posedge clk) begin
        div_start_d <= dut.div_start;
        if (dut.div_start && !div_start_d) div_start_cnt = div_start_cnt + 1;
    end

    task chk;
        input integer    cond;
        input [8*72-1:0] msg;
        begin
            if (cond) $display("CHECK_PASS : %0s", msg);
            else begin
                $display("CHECK_FAIL : %0s", msg);
                err = err + 1;
            end
        end
    endtask

    integer i;

    initial begin
        $display("=== tb_two_div ===");
        repeat (3) @(posedge clk);
        rst = 0;
        repeat (6) @(posedge clk);

        chk(r1 == 32'd200, "addiu r1 = 200");
        chk(r2 == 32'd7,   "addiu r2 = 7");
        chk(r3 == 32'd45,  "addiu r3 = 45");

        // 两条 div 各需约 40 拍，留 150 拍余量
        for (i = 0; i < 150; i = i + 1) @(posedge clk);

        $display("  FINAL: pc=%h r1=%0d r2=%0d r3=%0d r4=%0d r5=%0d",
                 pc, r1, r2, r3, r4, r5);
        $display("  div_start pulses = %0d (expect 2)", div_start_cnt);

        chk(r4 == 32'd28, "div #1: 200 / 7 = 28");
        chk(r5 == 32'd6,  "div #2: 45 / 7 = 6");
        chk(pc == 32'h14, "PC reached 0x14 (both divs done)");
        chk(div_start_cnt == 2, "div_start fired exactly twice (no duplicate)");

        if (err == 0) $display("=== RESULT: ALL CHECKS PASSED ===");
        else          $display("=== RESULT: %0d CHECK(S) FAILED ===", err);
        $finish;
    end

    initial begin
        #600000;
        $display("=== RESULT: TIMEOUT ===");
        $finish;
    end

endmodule