`timescale 1ns / 1ps
// =============================================================================
// tb_div_manual.v - 手动单步 + 在线加载（板子上的真实场景）
// -----------------------------------------------------------------------------
// 程序（两条连续 div）：
//   0x00 addiu $1,$0,200
//   0x04 addiu $2,$0,7
//   0x08 addiu $3,$0,45
//   0x0C div   $4,$1,$2    -> 28
//   0x10 div   $5,$3,$2    -> 6
//   0x14 j     0x14
//
// 场景：
//   1. 除法分区空着，CPU 走到 0x0C 停住
//   2. 加载模块（present 0->1）
//   3. 按 S0，第一条 div 完成
//   4. 再按 S0，第二条 div 完成（验证两条连续 div 都能算）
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
    wire [31:0] r3 = dut.u_regfile.regs[3];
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

    task step;
        begin
            @(negedge clk); cpu_ce = 1;
            @(negedge clk); cpu_ce = 0;
        end
    endtask

    initial begin
        $display("=== tb_div_manual（两条 div + 手动单步 + 热加载）===");

        force dut.div_present = 1'b0;   // 除法分区初始为空

        repeat (3) @(posedge clk);
        rst = 0;
        repeat (4) @(posedge clk);

        step;  $display("  step1: pc=%h r1=%0d", pc, r1);
        step;  $display("  step2: pc=%h r2=%0d", pc, r2);
        step;  $display("  step3: pc=%h r3=%0d", pc, r3);
        step;  $display("  step4: pc=%h (should be at div #1)", pc);

        chk(pc == 32'h0C, "PC reached div #1 at 0x0C");
        chk(r1 == 32'd200, "r1 = 200");
        chk(r2 == 32'd7,   "r2 = 7");
        chk(r3 == 32'd45,  "r3 = 45");

        // 继续按 S0，模块还没加载，应该停在原地
        repeat (3) step;
        $display("  [1] empty div, extra steps: pc=%h r4=%0d", pc, r4);
        chk(pc == 32'h0C, "PC stuck at 0x0C while div module absent");
        chk(r4 == 32'd0, "r4 stays 0");

        // ---- 加载模块 ----
        $display("  [2] === hot load: present 0 -> 1 ===");
        release dut.div_present;
        repeat (80) @(posedge clk);

        $display("  [3] after load, no cpu_ce: pc=%h r4=%0d", pc, r4);
        chk(pc == 32'h0C, "PC stays at 0x0C without cpu_ce (manual mode)");

        // ---- 按一次 S0，第一条 div 完成 ----
        $display("  [4] press S0 -> div #1");
        step;
        repeat (80) @(posedge clk);
        $display("  [5] after S0: pc=%h r4=%0d", pc, r4);
        chk(r4 == 32'd28, "div #1: 200/7 = 28 landed in r4");
        chk(pc == 32'h10, "PC advanced to div #2 at 0x10");

        // ---- 再按一次 S0，第二条 div 完成 ----
        $display("  [6] press S0 -> div #2");
        step;
        repeat (80) @(posedge clk);
        $display("  [7] after S0: pc=%h r5=%0d", pc, r5);
        chk(r5 == 32'd6, "div #2: 45/7 = 6 landed in r5");
        chk(pc == 32'h14, "PC advanced to 0x14");

        if (err == 0) $display("=== RESULT: ALL CHECKS PASSED ===");
        else          $display("=== RESULT: %0d CHECK(S) FAILED ===", err);
        $finish;
    end

    initial begin
        #800000;
        $display("=== RESULT: TIMEOUT ===");
        $finish;
    end

endmodule