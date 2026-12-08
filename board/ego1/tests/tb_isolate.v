`timescale 1ns / 1ps
// =============================================================================
// tb_isolate.v - 验证除法分区隔离位（对应板上 SW5）
// -----------------------------------------------------------------------------
// 程序（两条连续 div）：
//   0x00 addiu $1,$0,200
//   0x04 addiu $2,$0,7
//   0x08 addiu $3,$0,45
//   0x0C div   $4,$1,$2    -> 28
//   0x10 div   $5,$3,$2    -> 6
//   0x14 j     0x14
//
// 期望：
//   div_iso=0 -> 两条 div 都能算
//   div_iso=1 -> CPU 停在第一条 div 上等待
//   拨回 0   -> 自动继续
// =============================================================================

module tb_isolate;

    reg clk = 0;
    reg rst = 1;
    always #5 clk = ~clk;

    reg mul_iso = 0;
    reg div_iso = 0;

    wire [31:0] pc, instruction;
    cpu_top dut (
        .clk(clk), .rst(rst),
        .mul_isolate(mul_iso),
        .div_isolate(div_iso),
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

    integer i;

    initial begin
        $display("=== tb_isolate（两条 div）===");

        repeat (3) @(posedge clk);
        rst = 0;
        repeat (6) @(posedge clk);

        chk(r1 == 32'd200, "addiu r1 = 200");

        // ---- 不隔离：两条 div 都完成 ----
        for (i = 0; i < 150; i = i + 1) @(posedge clk);
        $display("  no-iso   : pc=%h r4=%0d r5=%0d", pc, r4, r5);
        chk(r4 == 32'd28, "div #1 = 28 (not isolated)");
        chk(r5 == 32'd6,  "div #2 = 6 (not isolated)");
        chk(pc == 32'h14, "PC reached 0x14");

        // ---- 隔离：复位后开隔离 ----
        $display("  --- reset with div_iso=1 ---");
        rst = 1;
        repeat (2) @(posedge clk);
        div_iso = 1;
        rst = 0;
        repeat (6) @(posedge clk);

        for (i = 0; i < 80; i = i + 1) @(posedge clk);
        $display("  div_iso=1: pc=%h r4=%0d r5=%0d", pc, r4, r5);
        chk(pc == 32'h0C, "PC held at div #1 (0x0C) while isolated");
        chk(r4 == 32'd0,  "r4 stays 0 while isolated");
        chk(r5 == 32'd0,  "r5 stays 0 while isolated");

        // ---- 释放隔离 ----
        $display("  --- release isolation ---");
        div_iso = 0;
        for (i = 0; i < 150; i = i + 1) @(posedge clk);

        $display("  after release: pc=%h r4=%0d r5=%0d", pc, r4, r5);
        chk(r4 == 32'd28, "div #1 completes after release");
        chk(r5 == 32'd6,  "div #2 completes after release");
        chk(pc == 32'h14, "PC advanced to 0x14 after release");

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