
`timescale 1ns / 1ps

module load_unit(
    input wire [31:0] data,
    input wire [1:0] addr_low,
    input wire [2:0] load_type,

    output reg [31:0] real_data
);

    reg [7:0] byte_data;
    reg [15:0] half_data;

    always @(*) begin

        // 1. 根据地址选择字节
        case (addr_low)
            2'b00: byte_data = data[7:0];
            2'b01: byte_data = data[15:8];
            2'b10: byte_data = data[23:16];
            2'b11: byte_data = data[31:24];
            default: byte_data = 8'b0;
        endcase

        // 2. 根据地址选择半字
        case (addr_low)
            2'b00: half_data = data[15:0];
            2'b10: half_data = data[31:16];
            default: half_data = 16'b0;
        endcase

        // 3. 根据指令类型处理数据
        case (load_type)

            // lw
            3'b000: real_data = data;

            // lh：符号扩展
            3'b001: real_data =
                {{16{half_data[15]}}, half_data};

            // lhu：零扩展
            3'b010: real_data =
                {16'b0, half_data};

            // lb：符号扩展
            3'b011: real_data =
                {{24{byte_data[7]}}, byte_data};

            // lbu：零扩展
            3'b100: real_data =
                {24'b0, byte_data};

            default: real_data = 32'b0;

        endcase

    end

endmodule
