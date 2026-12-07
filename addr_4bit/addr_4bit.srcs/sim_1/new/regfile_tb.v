
`timescale 1ns / 1ps

module regfile_tb;

    reg clk;
    reg rst;
    reg we;

    reg [4:0] read1;
    reg [4:0] read2;
    reg [4:0] write;
    reg [31:0] write_data;

    wire [31:0] read_data1;
    wire [31:0] read_data2;

    integer pass_count;
    integer fail_count;

    // 实例化寄存器堆
    regfile uut (
        .clk(clk),
        .rst(rst),
        .we(we),
        .read1(read1),
        .read2(read2),
        .write(write),
        .write_data(write_data),
        .read_data1(read_data1),
        .read_data2(read_data2)
    );

    // 产生时钟，周期为 10ns
    initial clk = 0;
    always #5 clk = ~clk;

    // 自动检查任务
    task check;
        input [31:0] expected1;
        input [31:0] expected2;
        begin
            #1;
            if (read_data1 === expected1 &&
                read_data2 === expected2) begin
                $display("[PASS] time=%0t rd1=%h rd2=%h",
                         $time, read_data1, read_data2);
                pass_count = pass_count + 1;
            end
            else begin
                $display("[FAIL] time=%0t", $time);
                $display("  Expected: rd1=%h rd2=%h",
                         expected1, expected2);
                $display("  Actual:   rd1=%h rd2=%h",
                         read_data1, read_data2);
                fail_count = fail_count + 1;
            end
        end
    endtask

    initial begin
        rst = 1;
        we = 0;
        read1 = 0;
        read2 = 0;
        write = 0;
        write_data = 0;
        pass_count = 0;
        fail_count = 0;

        $display("========== REGFILE TEST START ==========");

        // 1. 同步复位
        @(posedge clk);
        #1;
        read1 = 5;
        read2 = 10;
        check(0, 0);

        // 2. 验证同步写入
        @(negedge clk);
        rst = 0;
        we = 1;
        write = 5;
        write_data = 32'd100;
        read1 = 5;
        read2 = 0;

        // 上升沿之前不应该写入
        check(0, 0);

        @(posedge clk);
        check(100, 0);

        // 3. 写入另一个寄存器
        @(negedge clk);
        write = 10;
        write_data = 32'd200;

        @(posedge clk);
        #1;
        read1 = 5;
        read2 = 10;
        check(100, 200);

        // 4. 验证异步读取
        read1 = 10;
        read2 = 5;
        check(200, 100);

        // 5. 禁止写入 $zero
        @(negedge clk);
        write = 0;
        write_data = 32'd999;

        @(posedge clk);
        #1;
        read1 = 0;
        read2 = 10;
        check(0, 200);

        // 6. 关闭写使能
        @(negedge clk);
        we = 0;
        write = 5;
        write_data = 32'd999;

        @(posedge clk);
        #1;
        read1 = 5;
        read2 = 10;
        check(100, 200);

        // 7. 覆盖写入
        @(negedge clk);
        we = 1;
        write = 5;
        write_data = 32'd300;

        @(posedge clk);
        #1;
        read1 = 5;
        read2 = 10;
        check(300, 200);

        // 8. 再次复位
        @(negedge clk);
        rst = 1;
        we = 0;

        @(posedge clk);
        #1;
        read1 = 5;
        read2 = 10;
        check(0, 0);

        $display("========== REGFILE TEST FINISH ==========");
        $display("PASS = %0d", pass_count);
        $display("FAIL = %0d", fail_count);

        if (fail_count == 0)
            $display("ALL TESTS PASSED!");
        else
            $display("SOME TESTS FAILED!");

        $finish;
    end

endmodule
