
`timescale 1ns / 1ps

module cpu_top #(
    parameter USE_CLOCK_ENABLE = 0
)(
    input wire clk,
    input wire rst,
    input wire mul_isolate,

    // 仿真调试输出
    output wire [31:0] debug_pc,
    output wire [31:0] debug_instruction,

    // Optional board stepping interface; disabled by default for existing tests.
    input wire cpu_ce,
    output wire debug_reg_we,
    output wire [4:0] debug_reg_addr,
    output wire [31:0] debug_reg_data
);

    // =====================================
    // 1. PC与指令相关信号
    // =====================================

    wire [31:0] pc;
    wire [31:0] next_pc;
    wire [31:0] pc_plus4;
    wire [31:0] instruction;
    wire execute_enable;

    wire [31:0] branch_target;
    wire [31:0] jump_target;

    wire [1:0] PCsrc;

    // 指令字段
    wire [5:0] opcode;
    wire [4:0] rs;
    wire [4:0] rt;
    wire [4:0] rd;
    wire [4:0] shamt;
    wire [5:0] funct;
    wire [15:0] imm16;

    assign opcode = instruction[31:26];
    assign rs     = instruction[25:21];
    assign rt     = instruction[20:16];
    assign rd     = instruction[15:11];
    assign shamt  = instruction[10:6];
    assign funct  = instruction[5:0];
    assign imm16  = instruction[15:0];

    assign pc_plus4 = pc + 32'd4;


    // =====================================
    // 2. Controller控制信号
    // =====================================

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

    controller u_controller(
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


    // =====================================
    // 3. PC寄存器
    // =====================================

    PC u_pc(
        .clk(clk),
        .rst(rst),
        .next_pc(execute_enable ? next_pc : pc),
        .pc(pc)
    );


    // =====================================
    // 4. 指令存储器IMEM
    // =====================================

    imem u_imem(
        .pc(pc),
        .instruction(instruction)
    );


    // =====================================
    // 5. RegFile寄存器堆
    // =====================================

    wire [31:0] read_data1;
    wire [31:0] read_data2;

    wire [4:0] reg_write_addr;
    wire [31:0] reg_write_data;

    wire regfile_we;

    // 选择写回寄存器
    assign reg_write_addr =
        (RegDst == 2'b00) ? rt :
        (RegDst == 2'b01) ? rd :
        (RegDst == 2'b10) ? 5'd31 :
                            5'd0;

    // 复位期间禁止写入寄存器
    assign regfile_we = RegWrite & ~rst & execute_enable;

    regfile u_regfile(
        .clk(clk),
        .rst(rst),
        .we(regfile_we),

        .read1(rs),
        .read2(rt),

        .write(reg_write_addr),
        .write_data(reg_write_data),

        .read_data1(read_data1),
        .read_data2(read_data2)
    );
//动态乘法模块占位
wire [31:0] mul_result;
wire        mul_present;
wire is_mul   = (MemtoReg == 2'b11);
wire        mul_ready       = !mul_isolate && mul_present;
wire [31:0] mul_safe_result = mul_isolate ? 32'd0 : mul_result;
wire        mul_wait        = is_mul && !mul_ready;
assign execute_enable = (USE_CLOCK_ENABLE ? cpu_ce : 1'b1) && !mul_wait;
mul_slot u_mul (
    .a       (read_data1),
    .b       (read_data2),
    .result  (mul_result),
    .present (mul_present)
);

    // =====================================
    // 6. 立即数扩展模块
    // =====================================

    wire [31:0] imm_out;

    imm_ext u_imm_ext(
        .imm(imm16),
        .ExtSign(ExtSign),
        .imm_out(imm_out)
    );


    // =====================================
    // 7. ALU输入选择器
    // =====================================

    wire [31:0] alu_a;
    wire [31:0] alu_b;

    // ALU输入A：rs或者shamt
    assign alu_a =
        ALUASrc ? {27'b0, shamt} :
                  read_data1;

    // ALU输入B：rt或者立即数
    assign alu_b =
        ALUSrc ? imm_out :
                 read_data2;


    // =====================================
    // 8. ALU运算单元
    // =====================================

    wire [31:0] alu_result;
    wire alu_zero;
    wire alu_overflow;

    alu u_alu(
        .a(alu_a),
        .b(alu_b),
        .control(ALUControl),

        .s(alu_result),
        .zero(alu_zero),
        .overflow(alu_overflow)
    );


    // =====================================
    // 9. Store写掩码生成逻辑
    // =====================================

    reg [3:0] byte_we_raw;
    wire [3:0] byte_we;

    always @(*) begin

        byte_we_raw = 4'b0000;

        case (StoreType)

            // sw：写完整32位
            2'b01: begin
                if (alu_result[1:0] == 2'b00)
                    byte_we_raw = 4'b1111;
            end

            // sh：写16位
            2'b10: begin
                case (alu_result[1:0])
                    2'b00: byte_we_raw = 4'b0011;
                    2'b10: byte_we_raw = 4'b1100;
                    default: byte_we_raw = 4'b0000;
                endcase
            end

            // sb：写8位
            2'b11: begin
                byte_we_raw =
                    4'b0001 << alu_result[1:0];
            end

            default: begin
                byte_we_raw = 4'b0000;
            end

        endcase
    end

    // 复位期间禁止DMEM写入
    assign byte_we = (rst || !execute_enable) ? 4'b0000 :
                           byte_we_raw;


    // =====================================
    // 10. DMEM数据存储器
    // =====================================

    wire [31:0] mem_read_data;

    dmem u_dmem(
        .clk(clk),

        .byte_we(byte_we),
        .re(MemRead & ~rst),

        .ad(alu_result),
        .wdata(read_data2),

        .rdata(mem_read_data)
    );


    // =====================================
    // 11. Load Unit
    // =====================================

    wire [31:0] load_data;

    load_unit u_load_unit(
        .data(mem_read_data),
        .addr_low(alu_result[1:0]),
        .load_type(LoadType),
        .real_data(load_data)
    );


    // =====================================
    // 12. 寄存器写回MUX
    // =====================================

    assign reg_write_data =
        (MemtoReg == 2'b00) ? alu_result :
        (MemtoReg == 2'b01) ? load_data :
        (MemtoReg == 2'b10) ? pc_plus4 :
        (MemtoReg == 2'b11) ? mul_safe_result :
                              32'b0;


    // =====================================
    // 13. 分支地址计算
    // =====================================

    // SignExt(imm16) << 2
    assign branch_target =
        pc_plus4 +
        {{14{imm16[15]}}, imm16, 2'b00};


    // =====================================
    // 14. 跳转地址计算
    // =====================================

    assign jump_target = {
        pc_plus4[31:28],
        instruction[25:0],
        2'b00
    };


    // =====================================
    // 15. 分支条件判断
    // =====================================

    wire branch_taken;

    assign branch_taken =
        ((Branch == 2'b01) && alu_zero) ||
        ((Branch == 2'b10) && !alu_zero);


    // =====================================
    // 16. PCsrc控制信号
    // =====================================

    assign PCsrc =
        Jump         ? 2'b10 :
        branch_taken ? 2'b01 :
                       2'b00;


    // =====================================
    // 17. Next PC选择模块
    // =====================================

    next_pc u_next_pc(
        .PCsrc(PCsrc),

        .pc_plus4(pc_plus4),
        .b_ad(branch_target),
        .j_ad(jump_target),

        // jr目前不在32条指令范围内
        .jr_ad(read_data1),

        .next_pc(next_pc)
    );


    // =====================================
    // 18. 调试输出
    // =====================================

    assign debug_pc = pc;
    assign debug_instruction = instruction;
    assign debug_reg_we = regfile_we && (reg_write_addr != 5'd0);
    assign debug_reg_addr = reg_write_addr;
    assign debug_reg_data = reg_write_data;

endmodule
