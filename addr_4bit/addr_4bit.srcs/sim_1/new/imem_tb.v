
`timescale 1ns / 1ps

module imem_tb;

    reg [31:0] pc;
    wire [31:0] instruction;

    integer pass_count;
    integer fail_count;

    // 实例化指令存储器
    imem uut (
        .pc(pc),
        .instruction(instruction)
    );

    // 检查读取结果
    task check;
        input [31:0] test_pc;
        input [31:0] expected;
        begin
            pc = test_pc;
            #10;

            if (instruction === expected) begin
                $display("[PASS] PC=%h, instruction=%h",
                         pc, instruction);
                pass_count = pass_count + 1;
            end
            else begin
                $display("[FAIL] PC=%h, expected=%h, actual=%h",
                         pc, expected, instruction);
                fail_count = fail_count + 1;
            end
        end
    endtask

    initial begin
        pc = 32'b0;
        pass_count = 0;
        fail_count = 0;

        #10;

        $display("========== IMEM TEST START ==========");

        // 测试前四条指令
        check(32'h00000000, 32'h20080005);
        check(32'h00000004, 32'h20090003);
        check(32'h00000008, 32'h01095020);
        check(32'h0000000C, 32'hAC0A0000);

        // 测试异步读取：PC 可以直接跳转
        check(32'h00000008, 32'h01095020);
        check(32'h00000000, 32'h20080005);

        $display("========== IMEM TEST END ==========");
        $display("PASS = %0d, FAIL = %0d",
                 pass_count, fail_count);

        $finish;
    end

endmodule
