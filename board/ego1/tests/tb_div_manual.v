`timescale 1ns / 1ps
// =============================================================================
// tb_div_manual.v - 复现"手动单步模式下的热加载"
// -----------------------------------------------------------------------------
// 板子上是手动单步模式（SW0=0），cpu_ce 只在按 S0 时有一个脉冲。
// 这才是队友遇到问题的真实场景。
//
// 场景顺序：
//   1. 给 cpu_ce 脉冲，让 CPU 执行到 div 指令
//   2. 此时 div_present=0，CPU 停住
//   3. 加载模块（present 0->1）
//   4. 不再给 cpu_ce 脉冲 —— 看 CPU 能否自己继续
//   5. 再给一个 cpu_ce 脉冲 —— 看能否完成
// =============================================================================

module tb_div_manual;

    reg clk = 0;
    reg rst = 1;
    reg cpu_ce = 0;
    always #5 clk = ~clk;

    wire [31:0] pc, instruction;
    cpu_top #(.USE_CLOCK_ENABLE(1)) dut (
        .clk(clk), .rst(rst),
        .mul_isolate(1'b0), .div_isolate(1'b0),
        .cpu_ce(cpu_ce),
        .debug_pc(pc), .debug_instruction(instruction),
        .debug_reg_we(), .debug_reg_addr(), .debug_reg_data()
    );

    wire [31:0] r1 = dut.u_regfile.regs[1];
    wire [31:0] r2 = dut.u_regfile.regs[2];
    wire [31:0] r4 = dut.u_regfile.regs[4];
    wire [31:0] r5 = dut.u_regfile.regs[5];

    integer err = 0;
    task chk;
        input integer    cond;
        input [8*70-1:0] msg;
        begin
            if (cond) $display("CHECK_PASS : %0s", msg);
            else begin
                $display("CHECK_FAIL : %0s", msg);
                err = err + 1;
            end
        end
    endtask

    task step;   // 模拟按一次 S0
        begin
            @(negedge clk); cpu_ce = 1;
            @(negedge clk); cpu_ce = 0;
        end
    endtask

    integer i;

    initial begin
        $display("=== tb_div_manual（手动单步 + 热加载）===");

        force dut.div_present = 1'b0;   // 除法分区初始为空

        repeat (3) @(posedge clk);
        rst = 0;
        repeat (4) @(posedge clk);

        // 按 S0 逐条执行（手动模式：每条指令一个 cpu_ce 脉冲）
        step;  $display("  after step1: pc=%h r1=%0d", pc, r1);
        step;  $display("  after step2: pc=%h r2=%0d", pc, r2);
        step;  $display("  after step3: pc=%h r4=%0d", pc, r4);   // mul
        step;  $display("  after step4: pc=%h", pc);              // addiu r3
        step;  $display("  after step5: pc=%h (should reach div)", pc);

        chk(pc == 32'h10, "PC reached div instruction at 0x10");

        // ---- 再多给几个 cpu_ce 脉冲，模拟用户继续按 S0 ----
        repeat (3) step;
        $display("  [1] empty div, after extra steps: pc=%h r5=%0d div_st=%b present=%b",
                 pc, r5, dut.div_st, dut.div_present);
        chk(pc == 32'h10, "PC stuck at 0x10 while div module absent");
        chk(r5 == 32'd0, "r5 stays 0");

        // ---- 模拟加载模块 ----
        $display("  [2] === hot load: present 0 -> 1 ===");
        release dut.div_present;
        repeat (80) @(posedge clk);

        $display("  [3] after load, NO cpu_ce: pc=%h r5=%0d div_st=%b",
                 pc, r5, dut.div_st);
        chk(pc == 32'h10, "PC stays at 0x10 without cpu_ce (manual mode is normal)");

        // ---- 关键：再按一次 S0，看能否完成 ----
        $display("  [4] press S0 once more...");
        step;
        repeat (80) @(posedge clk);

        $display("  [5] after one more step: pc=%h r5=%0d div_st=%b",
                 pc, r5, dut.div_st);

        chk(r5 == 32'd3, "DIV result landed in r5 after one more S0");
        chk(pc == 32'h14, "PC advanced to 0x14 after one more S0");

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