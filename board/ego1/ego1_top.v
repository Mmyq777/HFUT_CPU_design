`timescale 1ns / 1ps

module ego1_top #(
    parameter integer CLOCK_HALF_PERIOD = 50, // 100 MHz / 100 = 1 MHz
    parameter integer DEBOUNCE_CYCLES = 10000, // 10 ms at 1 MHz
    parameter integer AUTO_CYCLES = 500000    // 2 instructions/second
)(
    input wire clk_100mhz,
    input wire btn_step,    // S0 / PB0, active high
    input wire btn_reset,   // S1 / PB1, active high
    input wire [5:0] sw,          // SW0..SW5（SW5 新增，用于隔离除法分区）
    output reg [15:0] led
);
    localparam integer DIV_WIDTH = (CLOCK_HALF_PERIOD < 2) ? 1 : $clog2(CLOCK_HALF_PERIOD);
    reg [DIV_WIDTH-1:0] div_count = 0;
    reg divided_clk = 1'b0;
    wire cpu_clk;

    // A flip-flop divider followed by a dedicated global clock buffer.
    // Register initial values are implemented by FPGA configuration INIT bits.
    always @(posedge clk_100mhz) begin
        if (div_count == CLOCK_HALF_PERIOD - 1) begin
            div_count <= 0;
            divided_clk <= ~divided_clk;
        end else begin
            div_count <= div_count + 1'b1;
        end
    end
    BUFG cpu_clk_buf (.I(divided_clk), .O(cpu_clk));

    (* ASYNC_REG = "TRUE" *) reg [7:0] input_meta = 0;
    (* ASYNC_REG = "TRUE" *) reg [7:0] input_sync = 0;
    always @(posedge cpu_clk) begin
        input_meta <= {sw, btn_reset, btn_step};
        input_sync <= input_meta;
    end

    // Guarantee reset even when the user does not press a button after download.
    reg [4:0] startup_count = 0;
    always @(posedge cpu_clk) begin
        if (!startup_count[4]) startup_count <= startup_count + 1'b1;
    end
    wire rst = !startup_count[4] || input_sync[1];
    wire step_pulse;
    button_debounce #(.STABLE_CYCLES(DEBOUNCE_CYCLES)) u_step (
        .clk(cpu_clk), .rst(rst), .button_sync(input_sync[0]), .pressed(step_pulse)
    );

    wire auto_mode = input_sync[2]; // SW0
    localparam integer AUTO_WIDTH = (AUTO_CYCLES < 2) ? 1 : $clog2(AUTO_CYCLES);
    reg [AUTO_WIDTH-1:0] auto_count = 0;
    always @(posedge cpu_clk) begin
        if (rst || !auto_mode || auto_count == AUTO_CYCLES - 1)
            auto_count <= 0;
        else
            auto_count <= auto_count + 1'b1;
    end
    wire cpu_ce = !rst && (auto_mode ? (auto_count == AUTO_CYCLES - 1) : step_pulse);
    wire [31:0] pc, instruction;
    wire reg_we;
    wire [4:0] reg_addr;
    wire [31:0] reg_data;
    cpu_top #(.USE_CLOCK_ENABLE(1)) u_cpu (
        .clk(cpu_clk), .rst(rst), .cpu_ce(cpu_ce),
        .debug_pc(pc), .debug_instruction(instruction),
        .mul_isolate(input_sync[6]),   // SW4：隔离乘法分区 u_mul
        .div_isolate(input_sync[7]),   // SW5：隔离除法分区 u_div
        .debug_reg_we(reg_we), .debug_reg_addr(reg_addr), .debug_reg_data(reg_data)
    );

    reg [31:0] last_write_data = 0;
    reg [4:0] last_write_addr = 0;
    reg [10:0] instruction_count = 0;
    always @(posedge cpu_clk) begin
        if (rst) begin
            last_write_data <= 0;
            last_write_addr <= 0;
            instruction_count <= 0;
        end else begin
            if (cpu_ce) instruction_count <= instruction_count + 1'b1;
            if (reg_we) begin
                last_write_data <= reg_data;
                last_write_addr <= reg_addr;
            end
        end
    end

    reg [31:0] display_data;
    always @(*) begin
        case (input_sync[4:3]) // SW2:SW1
            2'b00: display_data = pc;
            2'b01: display_data = last_write_data;
            2'b10: display_data = instruction;
            2'b11: display_data = {16'b0, last_write_addr, instruction_count};
        endcase
        led = input_sync[5] ? display_data[31:16] : display_data[15:0]; // SW3
    end
endmodule
