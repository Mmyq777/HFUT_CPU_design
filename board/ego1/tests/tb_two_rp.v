`timescale 1ns / 1ps
// =============================================================================
// tb_two_rp.v - 两个可重构分区的联合验证台
// -----------------------------------------------------------------------------
// 分区：
//   u_cpu/u_mul 【RP#1】 rm_empty / rm_mul     4 端口，组合乘法
//   u_cpu/u_div 【RP#2】 rm_div_empty / rm_div 9 端口，多周期除法
//
// 宏选择组合：
//   -d MUL_RM     用 rm_mul      (否则 rm_empty)
//   -d DIV_RM     用 rm_div      (否则 rm_div_empty)
//
// 程序（每个写回值互不相同，便于 LED 分辨）：
//   0x00 addiu $1,$0,7   -> r1 = 7
//   0x04 addiu $2,$0,2   -> r2 = 2
//   0x08 mul   $4,$1,$2  -> r4 = 14
//   0x0C addiu $3,$0,5   -> r3 = 5
//   0x10 div   $5,$1,$2  -> r5 = 3
//   0x14 j     0x14
// =============================================================================

module tb_two_rp;

    reg clk = 0;
    reg rst = 1;
    always #5 clk = ~clk;

    wire [31:0] pc, instruction, wb_data;
    wire        wb_we;
    wire [4:0]  wb_addr;

    cpu_top dut (
        .clk                (clk),
        .rst                (rst),
        .mul_isolate        (1'b0),
        .div_isolate        (1'b0),
        .cpu_ce             (1'b1),
        .debug_pc           (pc),
        .debug_instruction  (instruction),
        .debug_reg_we       (wb_we),
        .debug_reg_addr     (wb_addr),
        .debug_reg_data     (wb_data)
    );

    wire [31:0] r1 = dut.u_regfile.regs[1];
    wire [31:0] r2 = dut.u_regfile.regs[2];
    wire [31:0] r3 = dut.u_regfile.regs[3];
    wire [31:0] r4 = dut.u_regfile.regs[4];
    wire [31:0] r5 = dut.u_regfile.regs[5];

    integer err = 0;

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
        $display("=== tb_two_rp ===");
        repeat (3) @(posedge clk);
        rst = 0;
        repeat (6) @(posedge clk);

        chk(r1 == 32'd200, "addiu r1 = 200");
        chk(r2 == 32'd7, "addiu r2 = 7");

        // 留足时间：乘法 1 拍、除法 33 拍
        for (i = 0; i < 60; i = i + 1) @(posedge clk);

        $display("  FINAL: pc=%h r1=%0d r2=%0d r3=%0d r4=%0d r5=%0d",
                 pc, r1, r2, r3, r4, r5);

`ifdef MUL_RM
        chk(r4 == 32'd1400, "MUL 200 x 7 = 1400 (rm_mul)");
`else
        chk(r4 == 32'd0, "MUL skipped (rm_empty)");
`endif

`ifdef DIV_RM
        chk(r5 == 32'd28, "DIV 200 / 7 = 28 (rm_div)");
        chk(pc == 32'h14, "PC reached 0x14 (both partitions done)");
`else
        chk(r5 == 32'd0, "DIV skipped (rm_div_empty)");
`endif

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