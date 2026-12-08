
`timescale 1ns / 1ps

module cpu_top #(
    parameter USE_CLOCK_ENABLE = 0
)(
    input wire clk,
    input wire rst,
    input wire mul_isolate,     // 乘法分区 u_mul 隔离
    input wire div_isolate,     // 除法分区 u_div 隔离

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

    // 写回使能
    //
    // 注意：这里不能再用 ~rst 做门控。
    // 复位是同步的：复位释放后的第一拍，pc 已经指向 0x00、指令已译码，
    // 但上一拍 rst 仍为 1 —— 若用 ~rst 门控，第一条指令的写回会被吞掉，
    // 表现为"第一条 addiu 没生效"（实测现象）。
    //
    // 复位期间本来就由 execute_enable = 0 与 PC 保持 0 保证不执行，
    // regfile 自己在 rst 时也清零，所以这里只用 execute_enable 门控即可。
    assign regfile_we = RegWrite & execute_enable;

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
// =====================================================================
// 动态乘法模块插槽（可重构分区 u_mul）
// ---------------------------------------------------------------------
// 接口与最初版本一致（4 端口）：
//   a, b, result, present
//
//   present=1（rm_mul）  : 乘法器可用，直接用组合结果
//   present=0（rm_empty）: 乘法器不可用，CPU 停在 mul 指令上等待
//   mul_isolate=1        : 被隔离，等同不可用
//
// 这个分区只负责乘法。除法器在独立的第二个分区 u_div 里（接口不同，
// 那边是多周期的），两个分区互不影响。
// =====================================================================
wire [31:0] mul_result;
wire        mul_present;

// 指令类别（两个分区共用）：
//   MemtoReg==2'b11 表示"结果来自可重构分区"
//   funct==0x1A 的那条是除法，其余（opcode 0x1C）是乘法
wire is_div   = (MemtoReg == 2'b11) && (funct == 6'b011010);
wire is_mul   = (MemtoReg == 2'b11) && !is_div;   // 乘法指令（排除除法）

wire mul_ready       = !mul_isolate && mul_present;
wire [31:0] mul_safe_result = mul_isolate ? 32'd0 : mul_result;

mul_slot u_mul (
    .a       (read_data1),
    .b       (read_data2),
    .result  (mul_result),
    .present (mul_present)
);

// =====================================================================
// 动态除法模块插槽（可重构分区 u_div）
// ---------------------------------------------------------------------
// 与乘法分区完全独立，接口不同（多周期）：
//   clk, rst, a, b, start, result, ready, present, busy
//
//   present=1（rm_div）      : 除法器可用，start 后约 33 拍出结果
//   present=0（rm_div_empty）: 除法器不可用，CPU 停在 div 指令上等待
//   div_isolate=1            : 被隔离，等同不可用
//
// 三态握手：
//   S_IDLE : 还没为当前这条 div 指令发起过运算
//   S_REQ  : 已发 start，等 ready
//   S_GOT  : 结果已锁存，本拍可写回、PC 前进
//
// 关键点（曾经踩过的坑）：
//   必须用"结果有效"标志记住本次运算已完成，而不能只看状态机回到 IDLE。
//   因为 CPU 在手动单步模式下，PC 可能长时间停在同一条 div 上，
//   若只看状态，一回到 IDLE 就会再次触发 start，导致无限重复计算，
//   表现就是"加载后按 S0 还是不前进"。
// =====================================================================
wire [31:0] div_result;
wire        div_present;
wire        div_ready;      // 槽位：结果有效脉冲
wire        div_busy;       // 槽位：正在运算
wire        div_start;      // CPU → 槽位：启动脉冲

wire div_avail = !div_isolate && div_present;                  // 可用且未隔离

localparam [1:0] D_IDLE = 2'd0,
                 D_REQ  = 2'd1,
                 D_GOT  = 2'd2;

reg [1:0]  div_st;
reg [31:0] div_result_q;       // 锁存的结果（写回用）
reg        div_done;           // 本次 div 指令的结果已经拿到
reg [31:0] div_pc_q;           // 记录"哪条指令"已经算过（用 PC 区分）

// ---------------------------------------------------------------------
// 关键：用 PC 而不是 is_div 来区分"是不是另一条 div 指令"
//
// 踩过的坑：两条连续的 div 之间 is_div 一直是 1，
// 如果用 !is_div 来清 div_done，第二条 div 会因为 done 仍为 1 而被跳过，
// 直接拿第一条的旧结果写回。
//
// 正确做法：记录已完成的那条 div 的 PC。当前 PC 与它不同，
// 就说明遇到了一条新的 div 指令，需要清标志重新算。
// ---------------------------------------------------------------------
wire div_is_new = (pc != div_pc_q);      // 当前 div 与上次算过的不是同一条

// ---------------------------------------------------------------------
// 组合逻辑上的"这条指令算完了吗"
//
// 注意：不能直接用寄存器 div_done，因为它要等到下一拍才会被清。
// 用 div_done && !div_is_new 表示"当前 PC 上的这条指令已经算完"。
// 一旦 PC 换到另一条 div（div_is_new=1），立刻视为"没算过"，
// 本拍就重新拉高 div_start，CPU 继续等待。
// ---------------------------------------------------------------------
wire div_cur_done = div_done && !div_is_new;

// 只有"这条指令还没算过"且槽位可用时才发 start
assign div_start = is_div && div_avail && !div_cur_done && (div_st == D_IDLE) && !div_busy;

// CPU 是否为此停住：是 div 指令，且这条指令的结果还没拿到
assign div_wait = is_div && !div_cur_done;

always @(posedge clk) begin
    if (rst) begin
        div_st       <= D_IDLE;
        div_result_q <= 32'd0;
        div_done     <= 1'b0;
        div_pc_q     <= 32'hFFFF_FFFF;   // 复位后与任何 PC 都不同
    end else if (!is_div) begin
        // 不是除法指令：清状态，为下一条 div 做准备
        div_st       <= D_IDLE;
        div_done     <= 1'b0;
        div_pc_q     <= 32'hFFFF_FFFF;
    end else if (div_done && div_is_new) begin
        // 已拿到结果，但 PC 已经换到下一条 div（两条连续的 div）
        // → 当作一条新指令，清标志重新开始
        div_st   <= D_IDLE;
        div_done <= 1'b0;
        div_pc_q <= 32'hFFFF_FFFF;
    end else if (div_done) begin
        // 已经拿到结果，且还是同一条指令：保持，等 PC 前进
        div_st <= div_st;
    end else begin
        case (div_st)
            D_IDLE: begin
                if (div_start) div_st <= D_REQ;
            end
            D_REQ: begin
                if (div_ready) begin
                    div_result_q <= div_result;
                    div_st       <= D_GOT;
                    div_done     <= 1'b1;    // 记住已完成
                    div_pc_q     <= pc;      // 记住是哪条指令
                end
            end
            D_GOT: begin
                // 结果已锁存，回到 IDLE 但 div_done 保持 1
                div_st <= D_IDLE;
            end
            default: div_st <= D_IDLE;
        endcase
    end
end

div_slot u_div (
    .clk     (clk),
    .rst     (rst),
    .a       (read_data1),
    .b       (read_data2),
    .start   (div_start),
    .result  (div_result),
    .ready   (div_ready),
    .present (div_present),
    .busy    (div_busy)
);

// ---------------------------------------------------------------------
// 两个插槽合起来决定 CPU 是否等待
//   乘法：present=1 时组合就绪，无需等待
//   除法：必须等结果锁存（div_done），最多 33 拍
// ---------------------------------------------------------------------
wire mul_wait = is_mul && !mul_ready;

assign execute_enable = (USE_CLOCK_ENABLE ? cpu_ce : 1'b1) && !mul_wait && !div_wait;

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

    // 写回数据选择：
    //   MemtoReg==2'b11 表示结果来自可重构分区：
    //     div 指令 → 除法分区 u_div 锁存的结果
    //     其他     → 乘法分区 u_mul 的组合结果
    //   两个分区都可能让 CPU 原地等待（mul_wait / div_wait），
    //   等待期间不写回，所以不会采样到无效值。
    assign reg_write_data =
        (MemtoReg == 2'b00) ? alu_result :
        (MemtoReg == 2'b01) ? load_data :
        (MemtoReg == 2'b10) ? pc_plus4 :
        (MemtoReg == 2'b11) ? (is_div ? div_result_q : mul_safe_result) :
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
