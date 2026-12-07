
`timescale 1ns / 1ps

module tb_cpu_top;

    // =========================================
    // 1. 测试信号
    // =========================================

    reg clk;
    reg rst;

    wire [31:0] debug_pc;
    wire [31:0] debug_instruction;

    integer pass_count;
    integer fail_count;

    // =========================================
    // 2. 实例化CPU顶层
    // =========================================

    cpu_top uut (
        .clk(clk),
        .rst(rst),
        .debug_pc(debug_pc),
        .debug_instruction(debug_instruction)
    );

    // =========================================
    // 3. 生成时钟
    // 时钟周期10ns
    // =========================================

    initial begin
        clk = 1'b0;
    end

    always #5 clk = ~clk;

    // =========================================
    // 4. 通用数据检查任务
    // =========================================

    task check32;
        input [8*40-1:0] test_name;
        input [31:0] actual;
        input [31:0] expected;

        begin
            if (actual !== expected) begin
                $display(
                    "[FAIL] %s expected=%h actual=%h",
                    test_name, expected, actual
                );
                fail_count = fail_count + 1;
            end
            else begin
                $display("[PASS] %s", test_name);
                pass_count = pass_count + 1;
            end
        end
    endtask

    // =========================================
    // 5. 执行并检查一条指令
    // =========================================

    task execute_check;

        input [31:0] expected_pc;
        input [31:0] expected_inst;
        input [31:0] expected_next_pc;

        input [4:0]  check_reg;
        input [31:0] expected_reg_data;

        begin
            #1;

            // 检查取指地址
            check32(
                "Current PC",
                debug_pc,
                expected_pc
            );

            // 检查取出的指令
            check32(
                "Instruction",
                debug_instruction,
                expected_inst
            );

            // 检查下一条指令地址
            check32(
                "Next PC",
                uut.next_pc,
                expected_next_pc
            );

            // 等待本条指令提交
            @(posedge clk);
            #1;

            // 检查PC更新
            check32(
                "PC Update",
                debug_pc,
                expected_next_pc
            );

            // 检查寄存器写回
            // check_reg=0表示跳过写回检查
            if (check_reg != 5'd0) begin
                check32(
                    "Register Writeback",
                    uut.u_regfile.regs[check_reg],
                    expected_reg_data
                );
            end

            $display("--------------------------------");

        end
    endtask

    // =========================================
    // 6. 主测试过程
    // =========================================

    initial begin

        rst = 1'b1;
        pass_count = 0;
        fail_count = 0;

        $display("================================");
        $display("32-bit Single Cycle MIPS CPU");
        $display("Integration Test Start");
        $display("================================");

        // =====================================
        // CPU复位
        // =====================================

        repeat(2) @(posedge clk);

        @(negedge clk);
        rst = 1'b0;

        $display("CPU Reset Complete");

        // =====================================
        // Test 1 : addi $1,$0,5
        // =====================================

        $display("Test 1: addi $1,$0,5");

        execute_check(
            32'h00000000,
            32'h20010005,
            32'h00000004,
            5'd1,
            32'd5
        );

        // =====================================
        // Test 2 : addi $2,$0,3
        // =====================================

        $display("Test 2: addi $2,$0,3");

        execute_check(
            32'h00000004,
            32'h20020003,
            32'h00000008,
            5'd2,
            32'd3
        );

        // =====================================
        // Test 3 : add $3,$1,$2
        // =====================================

        $display("Test 3: add $3,$1,$2");

        execute_check(
            32'h00000008,
            32'h00221820,
            32'h0000000C,
            5'd3,
            32'd8
        );

        // =====================================
        // Test 4 : j 0x0000000C
        // =====================================

        $display("Test 4: Jump Self Loop");

        execute_check(
            32'h0000000C,
            32'h08000003,
            32'h0000000C,
            5'd0,
            32'd0
        );

        // =====================================
        // 7. 再观察两个周期
        // =====================================

        repeat(2) begin
            @(posedge clk);
            #1;

            check32(
                "Jump Loop PC",
                debug_pc,
                32'h0000000C
            );
        end

        // =====================================
        // 8. 最终寄存器状态检查
        // =====================================

        $display("Final Register Check:");

        check32(
            "Register $0",
            uut.u_regfile.regs[0],
            32'd0
        );

        check32(
            "Register $1",
            uut.u_regfile.regs[1],
            32'd5
        );

        check32(
            "Register $2",
            uut.u_regfile.regs[2],
            32'd3
        );

        check32(
            "Register $3",
            uut.u_regfile.regs[3],
            32'd8
        );

        // =====================================
        // 9. 测试结果统计
        // =====================================

        $display("");
        $display("================================");
        $display("CPU Integration Test Summary");
        $display("Passed : %0d", pass_count);
        $display("Failed : %0d", fail_count);
        $display("Total  : %0d", pass_count + fail_count);
        $display("================================");

        if (fail_count == 0) begin
            $display("ALL CPU TESTS PASSED!");
        end
        else begin
            $display("CPU INTEGRATION TEST FAILED!");
        end

        $finish;

    end

endmodule
