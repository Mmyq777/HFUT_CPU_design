
`timescale 1ns / 1ps

module PC_tb;

    reg clk;
    reg rst;
    reg [31:0] next_pc;

    wire [31:0] pc;

    integer pass_count;
    integer fail_count;

    // 实例化你编写的 PC 模块
    PC uut (
        .clk(clk),
        .rst(rst),
        .next_pc(next_pc),
        .pc(pc)
    );

    // 产生时钟：周期 10ns
    initial clk = 0;
    always #5 clk = ~clk;

    // 自动检查任务
    task check;
        input [31:0] expected;
        begin
            #1;
            if (pc === expected) begin
                $display("[PASS] time=%0t pc=%h",
                         $time, pc);
                pass_count = pass_count + 1;
            end
            else begin
                $display("[FAIL] time=%0t expected=%h actual=%h",
                         $time, expected, pc);
                fail_count = fail_count + 1;
            end
        end
    endtask

    initial begin
        rst = 1;
        next_pc = 32'd0;
        pass_count = 0;
        fail_count = 0;

        $display("========== PC TEST START ==========");

        // 测试1：同步复位
        @(posedge clk);
        check(32'd0);

        // 测试2：更新 PC = 4
        @(negedge clk);
        rst = 0;
        next_pc = 32'd4;

        @(posedge clk);
        check(32'd4);

        // 测试3：更新 PC = 8
        @(negedge clk);
        next_pc = 32'd8;

        @(posedge clk);
        check(32'd8);

        // 测试4：非上升沿修改 next_pc，PC 应保持为 8
        @(negedge clk);
        next_pc = 32'd100;
        check(32'd8);

        // 测试5：下一个上升沿，PC 更新为 100
        @(posedge clk);
        check(32'd100);

        // 测试6：再次同步复位
        @(negedge clk);
        rst = 1;

        // 复位信号拉高后，时钟上升沿前 PC 不应改变
        check(32'd100);

        @(posedge clk);
        check(32'd0);

        $display("========== PC TEST FINISH ==========");
        $display("PASS = %0d", pass_count);
        $display("FAIL = %0d", fail_count);

        if (fail_count == 0)
            $display("ALL TESTS PASSED!");
        else
            $display("SOME TESTS FAILED!");

        $finish;
    end

endmodule
