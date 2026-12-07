
`timescale 1ns / 1ps

module dmem_tb;

    reg clk;
    reg [3:0] byte_we;
    reg re;
    reg [31:0] ad;
    reg [31:0] wdata;

    wire [31:0] rdata;

    integer pass_count;
    integer fail_count;

    // 实例化数据存储器
    dmem uut (
        .clk(clk),
        .byte_we(byte_we),
        .re(re),
        .ad(ad),
        .wdata(wdata),
        .rdata(rdata)
    );

    // 产生时钟，周期10ns
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    // 写入测试任务
    task write_mem;
        input [31:0] addr;
        input [31:0] data;
        input [3:0] we;
        begin
            @(negedge clk);
            ad = addr;
            wdata = data;
            byte_we = we;

            // 等待上升沿完成写入
            @(posedge clk);
            #1;
            byte_we = 4'b0000;
        end
    endtask

    // 读取并检查结果
    task check;
        input [31:0] addr;
        input [31:0] expected;
        begin
            ad = addr;
            re = 1'b1;
            #2;

            if (rdata === expected) begin
                $display("[PASS] addr=%h, rdata=%h",
                         addr, rdata);
                pass_count = pass_count + 1;
            end
            else begin
                $display("[FAIL] addr=%h, expected=%h, actual=%h",
                         addr, expected, rdata);
                fail_count = fail_count + 1;
            end
        end
    endtask

    initial begin
        byte_we = 4'b0000;
        re = 1'b0;
        ad = 32'b0;
        wdata = 32'b0;

        pass_count = 0;
        fail_count = 0;

        $display("========== DMEM TEST START ==========");

        // TEST 1: sw 写入完整32位
        write_mem(32'h00000100, 32'h12345678, 4'b1111);
        check(32'h00000100, 32'h12345678);

        // TEST 2: sb 写入第二个字节
        write_mem(32'h00000101, 32'h000000AB, 4'b0010);
        check(32'h00000100, 32'h1234AB78);

        // TEST 3: sb 写入最高字节
        write_mem(32'h00000103, 32'h000000EF, 4'b1000);
        check(32'h00000100, 32'hEF34AB78);

        // TEST 4: sh 写入低16位
        write_mem(32'h00000100, 32'h0000CDEF, 4'b0011);
        check(32'h00000100, 32'hEF34CDEF);

        // TEST 5: sh 写入高16位
        write_mem(32'h00000102, 32'h00001357, 4'b1100);
        check(32'h00000100, 32'h1357CDEF);

        // TEST 6: sb 写入第三个字节
        write_mem(32'h00000102, 32'h00000099, 4'b0100);
        check(32'h00000100, 32'h1399CDEF);

        // TEST 7: sb 写入最低字节
        write_mem(32'h00000100, 32'h00000042, 4'b0001);
        check(32'h00000100, 32'h1399CD42);

        // TEST 8: 写入另一个地址
        write_mem(32'h00000104, 32'hDEADBEEF, 4'b1111);
        check(32'h00000104, 32'hDEADBEEF);

        // TEST 9: 检查原地址数据没有受到影响
        check(32'h00000100, 32'h1399CD42);

        // TEST 10: 读使能关闭
        re = 1'b0;
        #2;
        if (rdata === 32'b0) begin
            $display("[PASS] re=0, rdata=00000000");
            pass_count = pass_count + 1;
        end
        else begin
            $display("[FAIL] re=0, rdata=%h", rdata);
            fail_count = fail_count + 1;
        end

        // TEST 11: 重新开启读使能
        check(32'h00000104, 32'hDEADBEEF);

        // TEST 12: byte_we=0，不应写入
        write_mem(32'h00000104, 32'hFFFFFFFF, 4'b0000);
        check(32'h00000104, 32'hDEADBEEF);

        $display("========== DMEM TEST END ==========");
        $display("PASS = %0d, FAIL = %0d",
                 pass_count, fail_count);

        $finish;
    end

endmodule
