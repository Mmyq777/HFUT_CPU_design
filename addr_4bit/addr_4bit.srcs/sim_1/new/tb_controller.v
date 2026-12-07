
`timescale 1ns / 1ps

module tb_controller;

    reg [5:0] opcode;
    reg [5:0] funct;

    wire RegWrite;
    wire [1:0] RegDst;
    wire ALUSrc;
    wire ALUASrc;
    wire [3:0] ALUControl;
    wire ExtSign;
    wire MemRead;
    wire [1:0] StoreType;
    wire [2:0] LoadType;
    wire [1:0] MemtoReg;
    wire [1:0] Branch;
    wire Jump;

    // 实例化被测试的控制器
    controller uut (
        .opcode(opcode),
        .funct(funct),
        .RegWrite(RegWrite),
        .RegDst(RegDst),
        .ALUSrc(ALUSrc),
        .ALUASrc(ALUASrc),
        .ALUControl(ALUControl),
        .ExtSign(ExtSign),
        .MemRead(MemRead),
        .StoreType(StoreType),
        .LoadType(LoadType),
        .MemtoReg(MemtoReg),
        .Branch(Branch),
        .Jump(Jump)
    );

    // 将所有控制信号组合成21位向量
    wire [20:0] actual;

    assign actual = {
        RegWrite,       // 1
        RegDst,         // 2
        ALUSrc,         // 1
        ALUASrc,        // 1
        ALUControl,     // 4
        ExtSign,        // 1
        MemRead,        // 1
        StoreType,      // 2
        LoadType,       // 3
        MemtoReg,       // 2
        Branch,         // 2
        Jump            // 1
    };

    integer pass_count;
    integer fail_count;

    // 通用测试任务
    task check;
        input [8*16-1:0] inst_name;
        input [5:0] op;
        input [5:0] fn;
        input [20:0] expected;

        begin
            opcode = op;
            funct = fn;

            #10;

            if (actual !== expected) begin
                $display("[FAIL] %s", inst_name);
                $display(" opcode=%b funct=%b", op, fn);
                $display(" expected=%b", expected);
                $display(" actual  =%b", actual);
                $display("--------------------------------");
                fail_count = fail_count + 1;
            end
            else begin
                $display("[PASS] %s", inst_name);
                pass_count = pass_count + 1;
            end
        end
    endtask

    initial begin

        opcode = 0;
        funct = 0;
        pass_count = 0;
        fail_count = 0;

        #10;

        // 信号排列顺序：
        // RW_RD_BS_AS_AC_EX_MR_ST_LT_WB_BR_JP


        // =====================================
        // 一、R型指令 (13条)
        // =====================================

        check("add", 6'h00, 6'h20,
            21'b1_01_0_0_0000_1_0_00_000_00_00_0);

        check("addu", 6'h00, 6'h21,
            21'b1_01_0_0_0000_1_0_00_000_00_00_0);

        check("sub", 6'h00, 6'h22,
            21'b1_01_0_0_0001_1_0_00_000_00_00_0);

        check("subu", 6'h00, 6'h23,
            21'b1_01_0_0_0001_1_0_00_000_00_00_0);

        check("and", 6'h00, 6'h24,
            21'b1_01_0_0_0010_1_0_00_000_00_00_0);

        check("or", 6'h00, 6'h25,
            21'b1_01_0_0_0011_1_0_00_000_00_00_0);

        check("xor", 6'h00, 6'h26,
            21'b1_01_0_0_0100_1_0_00_000_00_00_0);

        check("nor", 6'h00, 6'h27,
            21'b1_01_0_0_0101_1_0_00_000_00_00_0);

        check("slt", 6'h00, 6'h2a,
            21'b1_01_0_0_0110_1_0_00_000_00_00_0);

        check("sltu", 6'h00, 6'h2b,
            21'b1_01_0_0_0111_1_0_00_000_00_00_0);

        check("sll", 6'h00, 6'h00,
            21'b1_01_0_1_1000_1_0_00_000_00_00_0);

        check("srl", 6'h00, 6'h02,
            21'b1_01_0_1_1001_1_0_00_000_00_00_0);

        check("sra", 6'h00, 6'h03,
            21'b1_01_0_1_1010_1_0_00_000_00_00_0);


        // =====================================
        // 二、I型算术逻辑指令 (7条)
        // =====================================

        check("addi", 6'h08, 6'h00,
            21'b1_00_1_0_0000_1_0_00_000_00_00_0);

        check("addiu", 6'h09, 6'h00,
            21'b1_00_1_0_0000_1_0_00_000_00_00_0);

        check("andi", 6'h0c, 6'h00,
            21'b1_00_1_0_0010_0_0_00_000_00_00_0);

        check("ori", 6'h0d, 6'h00,
            21'b1_00_1_0_0011_0_0_00_000_00_00_0);

        check("xori", 6'h0e, 6'h00,
            21'b1_00_1_0_0100_0_0_00_000_00_00_0);

        check("slti", 6'h0a, 6'h00,
            21'b1_00_1_0_0110_1_0_00_000_00_00_0);

        check("sltiu", 6'h0b, 6'h00,
            21'b1_00_1_0_0111_1_0_00_000_00_00_0);


        // =====================================
        // 三、Load指令 (5条)
        // =====================================

        check("lw", 6'h23, 6'h00,
            21'b1_00_1_0_0000_1_1_00_000_01_00_0);

        check("lb", 6'h20, 6'h00,
            21'b1_00_1_0_0000_1_1_00_011_01_00_0);

        check("lbu", 6'h24, 6'h00,
            21'b1_00_1_0_0000_1_1_00_100_01_00_0);

        check("lh", 6'h21, 6'h00,
            21'b1_00_1_0_0000_1_1_00_001_01_00_0);

        check("lhu", 6'h25, 6'h00,
            21'b1_00_1_0_0000_1_1_00_010_01_00_0);


        // =====================================
        // 四、Store指令 (3条)
        // =====================================

        check("sw", 6'h2b, 6'h00,
            21'b0_00_1_0_0000_1_0_01_000_00_00_0);

        check("sb", 6'h28, 6'h00,
            21'b0_00_1_0_0000_1_0_11_000_00_00_0);

        check("sh", 6'h29, 6'h00,
            21'b0_00_1_0_0000_1_0_10_000_00_00_0);


        // =====================================
        // 五、分支指令 (2条)
        // =====================================

        check("beq", 6'h04, 6'h00,
            21'b0_00_0_0_0001_1_0_00_000_00_01_0);

        check("bne", 6'h05, 6'h00,
            21'b0_00_0_0_0001_1_0_00_000_00_10_0);


        // =====================================
        // 六、J型指令 (2条)
        // =====================================

        check("j", 6'h02, 6'h00,
            21'b0_00_0_0_0000_1_0_00_000_00_00_1);

        check("jal", 6'h03, 6'h00,
            21'b1_10_0_0_0000_1_0_00_000_10_00_1);


        // =====================================
        // 七、非法指令 (2条)
        // =====================================

        // 非法R型funct
        check("invalid R", 6'h00, 6'h3f,
            21'b0_01_0_0_0000_1_0_00_000_00_00_0);

        // 非法opcode
        check("invalid opcode", 6'h3f, 6'h00,
            21'b0_00_0_0_0000_1_0_00_000_00_00_0);


        // =====================================
        // 测试结果统计
        // =====================================

        $display("");
        $display("================================");
        $display("Controller Test Summary");
        $display("Passed : %0d", pass_count);
        $display("Failed : %0d", fail_count);
        $display("Total  : %0d", pass_count + fail_count);
        $display("================================");

        if (fail_count == 0) begin
            $display("ALL TESTS PASSED!");
            $finish;
        end
        else begin
            $display("CONTROLLER TEST FAILED!");
            $stop;
        end

    end

endmodule
