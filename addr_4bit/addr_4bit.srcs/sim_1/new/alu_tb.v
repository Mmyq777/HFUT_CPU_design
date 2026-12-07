
`timescale 1ns / 1ps

module alu_tb;

    reg  [31:0] a;
    reg  [31:0] b;
    reg  [3:0]  control;

    wire [31:0] s;
    wire zero;
    wire overflow;

    integer pass_count;
    integer fail_count;

    // 实例化待测 ALU
    alu uut (
        .a(a),
        .b(b),
        .control(control),
        .s(s),
        .zero(zero),
        .overflow(overflow)
    );

    // 自动检查任务
    task check;
        input [31:0] test_a;
        input [31:0] test_b;
        input [3:0]  test_control;
        input [31:0] expected_s;
        input expected_zero;
        input expected_overflow;
        begin
            a = test_a;
            b = test_b;
            control = test_control;

            #10;  // 等待组合逻辑稳定

            if (s === expected_s &&
                zero === expected_zero &&
                overflow === expected_overflow) begin

                $display("[PASS] control=%b a=%h b=%h s=%h zero=%b overflow=%b",
                         control, a, b, s, zero, overflow);
                pass_count = pass_count + 1;

            end else begin

                $display("[FAIL] control=%b a=%h b=%h", control, a, b);
                $display("       Expected: s=%h zero=%b overflow=%b",
                         expected_s, expected_zero, expected_overflow);
                $display("       Actual:   s=%h zero=%b overflow=%b",
                         s, zero, overflow);

                fail_count = fail_count + 1;
            end
        end
    endtask

    initial begin
        a = 0;
        b = 0;
        control = 0;
        pass_count = 0;
        fail_count = 0;

        $display("========== ALU TEST START ==========");

        // 1. ADD
        check(32'd10, 32'd20, 4'b0000, 32'd30, 0, 0);
        check(32'h7FFFFFFF, 32'd1, 4'b0000,
              32'h80000000, 0, 1);
        check(32'hFFFFFFFF, 32'd1, 4'b0000,
              32'd0, 1, 0);

        // 2. SUB
        check(32'd20, 32'd10, 4'b0001, 32'd10, 0, 0);
        check(32'd10, 32'd10, 4'b0001, 32'd0, 1, 0);
        check(32'h7FFFFFFF, 32'hFFFFFFFF, 4'b0001,
              32'h80000000, 0, 1);

        // 3. AND
        check(32'hF0F0F0F0, 32'h0FF00FF0, 4'b0010,
              32'h00F000F0, 0, 0);

        // 4. OR
        check(32'hF0000000, 32'h0000000F, 4'b0011,
              32'hF000000F, 0, 0);

        // 5. XOR
        check(32'hAAAAAAAA, 32'h55555555, 4'b0100,
              32'hFFFFFFFF, 0, 0);

        // 6. NOR
        check(32'h00000000, 32'h00000000, 4'b0101,
              32'hFFFFFFFF, 0, 0);

        // 7. SLT (signed)
        check(32'hFFFFFFFF, 32'd1, 4'b0110,
              32'd1, 0, 0);
        check(32'd10, 32'd5, 4'b0110,
              32'd0, 1, 0);

        // 8. SLTU (unsigned)
        check(32'hFFFFFFFF, 32'd1, 4'b0111,
              32'd0, 1, 0);
        check(32'd1, 32'hFFFFFFFF, 4'b0111,
              32'd1, 0, 0);

        // 9. SLL
        // a 为移位量，b 为待移位数据
        check(32'd2, 32'h00000001, 4'b1000,
              32'h00000004, 0, 0);
        check(32'd4, 32'hF0000000, 4'b1000,
              32'h00000000, 1, 0);

        // 10. SRL
        check(32'd2, 32'h80000000, 4'b1001,
              32'h20000000, 0, 0);

        // 11. SRA
        check(32'd2, 32'hFFFFFFF8, 4'b1010,
              32'hFFFFFFFE, 0, 0);
        check(32'd2, 32'h80000000, 4'b1010,
              32'hE0000000, 0, 0);

        // 12. DEFAULT
        check(32'd10, 32'd20, 4'b1111,
              32'd0, 1, 0);

        $display("========== ALU TEST FINISH ==========");
        $display("PASS = %0d", pass_count);
        $display("FAIL = %0d", fail_count);

        if (fail_count == 0)
            $display("ALL TESTS PASSED!");
        else
            $display("SOME TESTS FAILED!");

        $finish;
    end

endmodule
