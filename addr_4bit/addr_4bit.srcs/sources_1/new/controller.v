
`timescale 1ns / 1ps

module controller(
    input wire [5:0] opcode,
    input wire [5:0] funct,

    // 寄存器控制
    output reg       RegWrite,
    output reg [1:0] RegDst,

    // ALU控制
    output reg       ALUSrc,
    output reg       ALUASrc,
    output reg [3:0] ALUControl,

    // 立即数扩展控制
    output reg       ExtSign,

    // 数据存储器控制
    output reg       MemRead,
    output reg [1:0] StoreType,
    output reg [2:0] LoadType,

    // 写回控制
    output reg [1:0] MemtoReg,

    // 分支与跳转控制
    output reg [1:0] Branch,
    output reg       Jump
);

always @(*) begin

    // =========================
    // 1. 默认控制信号
    // =========================
    RegWrite   = 1'b0;
    RegDst     = 2'b00;

    ALUSrc     = 1'b0;
    ALUASrc    = 1'b0;
    ALUControl = 4'b0000;

    ExtSign    = 1'b1;

    MemRead    = 1'b0;
    StoreType  = 2'b00;
    LoadType   = 3'b000;

    MemtoReg   = 2'b00;

    Branch     = 2'b00;
    Jump       = 1'b0;


    case (opcode)

        // =========================
        // 2. R型指令 (13条)
        // =========================
        6'b000000: begin

            RegWrite = 1'b1;
            RegDst   = 2'b01;

            case (funct)

                // add / addu
                6'b100000,
                6'b100001: begin
                    ALUControl = 4'b0000;
                end

                // sub / subu
                6'b100010,
                6'b100011: begin
                    ALUControl = 4'b0001;
                end

                // and
                6'b100100: begin
                    ALUControl = 4'b0010;
                end

                // or
                6'b100101: begin
                    ALUControl = 4'b0011;
                end

                // xor
                6'b100110: begin
                    ALUControl = 4'b0100;
                end

                // nor
                6'b100111: begin
                    ALUControl = 4'b0101;
                end

                // slt
                6'b101010: begin
                    ALUControl = 4'b0110;
                end

                // sltu
                6'b101011: begin
                    ALUControl = 4'b0111;
                end

                // sll
                6'b000000: begin
                    ALUControl = 4'b1000;
                    ALUASrc    = 1'b1;
                end

                // srl
                6'b000010: begin
                    ALUControl = 4'b1001;
                    ALUASrc    = 1'b1;
                end

                // sra
                6'b000011: begin
                    ALUControl = 4'b1010;
                    ALUASrc    = 1'b1;
                end

                // div  (R 型，funct = 0x1A)
                // 与 mul 一样走可重构槽位：MemtoReg=2'b11 表示"结果来自槽位"
                // rd 由 RegDst=2'b01 取得，写回商 a/b
                6'b011010: begin
                    RegWrite = 1'b1;
                    RegDst   = 2'b01;
                    MemtoReg = 2'b11;
                end

               
                // 未定义的R型指令
                default: begin
                    RegWrite = 1'b0;
                end

            endcase
        end


        // =========================
        // 3. I型指令 (17条)
        // =========================

        // addi / addiu
        6'b001000,
        6'b001001: begin
            RegWrite   = 1'b1;
            RegDst     = 2'b00;
            ALUSrc     = 1'b1;
            ALUControl = 4'b0000;
            ExtSign    = 1'b1;
        end

        // andi
        6'b001100: begin
            RegWrite   = 1'b1;
            ALUSrc     = 1'b1;
            ALUControl = 4'b0010;
            ExtSign    = 1'b0;
        end

        // ori
        6'b001101: begin
            RegWrite   = 1'b1;
            ALUSrc     = 1'b1;
            ALUControl = 4'b0011;
            ExtSign    = 1'b0;
        end

        // xori
        6'b001110: begin
            RegWrite   = 1'b1;
            ALUSrc     = 1'b1;
            ALUControl = 4'b0100;
            ExtSign    = 1'b0;
        end

        // slti
        6'b001010: begin
            RegWrite   = 1'b1;
            ALUSrc     = 1'b1;
            ALUControl = 4'b0110;
            ExtSign    = 1'b1;
        end

        // sltiu
        6'b001011: begin
            RegWrite   = 1'b1;
            ALUSrc     = 1'b1;
            ALUControl = 4'b0111;
            ExtSign    = 1'b1;
        end


        // =========================
        // Load指令 (5条)
        // =========================

        // lw
        6'b100011: begin
            RegWrite   = 1'b1;
            ALUSrc     = 1'b1;
            ALUControl = 4'b0000;
            MemRead    = 1'b1;
            LoadType   = 3'b000;
            MemtoReg   = 2'b01;
        end

        // lb
        6'b100000: begin
            RegWrite   = 1'b1;
            ALUSrc     = 1'b1;
            ALUControl = 4'b0000;
            MemRead    = 1'b1;
            LoadType   = 3'b011;
            MemtoReg   = 2'b01;
        end

        // lbu
        6'b100100: begin
            RegWrite   = 1'b1;
            ALUSrc     = 1'b1;
            ALUControl = 4'b0000;
            MemRead    = 1'b1;
            LoadType   = 3'b100;
            MemtoReg   = 2'b01;
        end

        // lh
        6'b100001: begin
            RegWrite   = 1'b1;
            ALUSrc     = 1'b1;
            ALUControl = 4'b0000;
            MemRead    = 1'b1;
            LoadType   = 3'b001;
            MemtoReg   = 2'b01;
        end

        // lhu
        6'b100101: begin
            RegWrite   = 1'b1;
            ALUSrc     = 1'b1;
            ALUControl = 4'b0000;
            MemRead    = 1'b1;
            LoadType   = 3'b010;
            MemtoReg   = 2'b01;
        end


        // =========================
        // Store指令 (3条)
        // =========================

        // sw
        6'b101011: begin
            ALUSrc     = 1'b1;
            ALUControl = 4'b0000;
            StoreType  = 2'b01;
        end

        // sb
        6'b101000: begin
            ALUSrc     = 1'b1;
            ALUControl = 4'b0000;
            StoreType  = 2'b11;
        end

        // sh
        6'b101001: begin
            ALUSrc     = 1'b1;
            ALUControl = 4'b0000;
            StoreType  = 2'b10;
        end


        // =========================
        // 分支指令 (2条)
        // =========================

        // beq
        6'b000100: begin
            ALUSrc     = 1'b0;
            ALUControl = 4'b0001;
            Branch     = 2'b01;
        end

        // bne
        6'b000101: begin
            ALUSrc     = 1'b0;
            ALUControl = 4'b0001;
            Branch     = 2'b10;
        end


        // =========================
        // 4. J型指令 (2条)
        // =========================

        // j
        6'b000010: begin
            Jump = 1'b1;
        end

        // jal
        6'b000011: begin
            Jump     = 1'b1;
            RegWrite = 1'b1;
            RegDst   = 2'b10;
            MemtoReg = 2'b10;
        end
        // mul rd, rs, rt
        6'b011100: begin
                    if (funct == 6'b000010) begin
                    RegWrite = 1'b1;
                    RegDst   = 2'b01;  // 目的寄存器选 rd
                    MemtoReg = 2'b11;  // 写回数据选乘积
                    end
                end

        // =========================
        // 未定义指令
        // =========================
        default: begin
            // 保持默认值，关闭写使能
        end

    endcase

end

endmodule
