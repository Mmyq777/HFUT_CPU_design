`timescale 1ns / 1ps
// =============================================================================
// tb_div_hotswap.v - 复现"运行中加载除法模块"的场景
// -----------------------------------------------------------------------------
// 场景：CPU 停在 div 指令上等待（division 分区当时是空的），
//       然后模拟"在线加载"——把 present 从 0 变成 1，看 CPU 能否继续。
//
// 做法：用 force/release 控制 div_present，
//       模拟 Vivado 下载部分比特流后 present 变高。
// =============================================================================

module tb_div_hotswap;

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
        $display("=== tb_div_hotswap ===");

        // 模拟"除法分区是空的"
        force dut.div_present = 1'b0;

        repeat (3) @(posedge clk);
        rst = 0;
        repeat (6) @(posedge clk);

        chk(r1 == 32'd5, "addiu r1 = 5");
        chk(r2 == 32'd3, "addiu r2 = 3");

        // 等 CPU 走到 div（乘法分区是 rm_mul，所以能顺利过 mul）
        repeat (60) @(posedge clk);

        $display("  [1] 空除法分区时: pc=%h r4=%0d r5=%0d div_st=%b div_present=%b",
                 pc, r4, r5, dut.div_st, dut.div_present);

        chk(pc == 32'h10, "PC held at 0x10 (waiting for div module)");
        chk(r4 == 32'd15, "MUL completed before (15)");
        chk(r5 == 32'd0, "r5 still 0");

        // ---------------------------------------------- 模拟在线加载
        $display("  [2] === 模拟在线加载除法模块 (present 0 -> 1) ===");
        release dut.div_present;

        // 加载后留足时间
        repeat (80) @(posedge clk);

        $display("  [3] 加载后: pc=%h r4=%0d r5=%0d div_st=%b div_present=%b",
                 pc, r4, r5, dut.div_st, dut.div_present);

        chk(r5 == 32'd1, "DIV 5/3 = 1 after hot load (no reset!)");
        chk(pc == 32'h14, "PC advanced to 0x14 without reset");

        if (err == 0) $display("=== RESULT: ALL CHECKS PASSED ===");
        else          $display("=== RESULT: %0d CHECK(S) FAILED ===", err);
        $finish;
    end

    initial begin
        #400000;
        $display("=== RESULT: TIMEOUT ===");
        $finish;
    end

endmodule