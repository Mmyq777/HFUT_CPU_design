`timescale 1ns / 1ps
// =============================================================================
// tb_isolate.v - 验证两个分区的隔离位行为（对应板上 SW4 / SW5）
// -----------------------------------------------------------------------------
// 期望行为（与乘法现有行为一致）：
//   div_isolate=1 时，即使除法模块已加载，CPU 也要停在 div 指令上等待；
//   把 div_isolate 拨回 0，CPU 才自动继续。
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
        $display("=== tb_isolate ===");

        repeat (3) @(posedge clk);
        rst = 0;
        repeat (6) @(posedge clk);
        chk(r1 == 32'd7, "addiu r1 = 5");

        for (i = 0; i < 60; i = i + 1) @(posedge clk);
        chk(r4 == 32'd14, "MUL ok when not isolated");
        chk(pc == 32'h14, "both partitions ran to 0x14");

        // ---------------------------------------- 隔离测试：复位后开隔离
        $display("  --- reset with div_iso=1 ---");
        rst = 1;
        repeat (2) @(posedge clk);
        div_iso = 1;
        rst = 0;
        repeat (6) @(posedge clk);

        for (i = 0; i < 60; i = i + 1) @(posedge clk);
        $display("  div_iso=1: pc=%h r4=%0d r5=%0d", pc, r4, r5);
        chk(r4 == 32'd14, "MUL still works while div isolated");
        chk(pc == 32'h10, "PC held at div (0x10) because div isolated");
        chk(r5 == 32'd0, "r5 stays 0 while isolated");

        // ---------------------------------------- 拨回 0，应自动继续
        $display("  --- release isolation (div_iso 1 -> 0) ---");
        div_iso = 0;
        for (i = 0; i < 80; i = i + 1) @(posedge clk);

        $display("  after release: pc=%h r5=%0d", pc, r5);
        chk(r5 == 32'd3, "DIV completes after releasing isolation");
        chk(pc == 32'h14, "PC advanced to 0x14 after release");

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