`timescale 1ns / 1ps

module tb_mul_writeback;
    reg clk = 0;
    reg rst = 1;
    always #5 clk = ~clk;

    wire [31:0] pc, instruction, wb_data;
    wire wb_we;
    wire [4:0] wb_addr;
    cpu_top dut (
        .clk(clk), .rst(rst), .cpu_ce(1'b1),
        .debug_pc(pc), .debug_instruction(instruction),
        .debug_reg_we(wb_we), .debug_reg_addr(wb_addr), .debug_reg_data(wb_data)
    );

    // Keep the multiplier and architectural state visible in the default wave window.
    wire mul_present = dut.mul_present;
    wire [31:0] a = dut.read_data1;
    wire [31:0] b = dut.read_data2;
    wire [1:0] MemtoReg = dut.MemtoReg;
    wire [31:0] mul_result = dut.mul_result;
    wire [31:0] reg4 = dut.u_regfile.regs[4];

    initial begin
        @(negedge clk);
        rst = 0;
        repeat (2) @(negedge clk);
        if (pc !== 32'h8 || instruction !== 32'h70222002)
            $fatal(1, "Expected MUL at PC=8, got PC=%h instruction=%h", pc, instruction);
        if (mul_present !== 1'b1 || a !== 5 || b !== 3 || mul_result !== 15)
            $fatal(1, "Multiplier: present=%b a=%d b=%d result=%d", mul_present, a, b, mul_result);
        if (MemtoReg !== 2'b11 || wb_we !== 1'b1 || wb_addr !== 5'd4 || wb_data !== 15)
            $fatal(1, "Writeback: MemtoReg=%b we=%b addr=%d data=%d", MemtoReg, wb_we, wb_addr, wb_data);

        @(negedge clk);
        if (reg4 !== 15 || pc !== 32'hc)
            $fatal(1, "After MUL: reg4=%d PC=%h", reg4, pc);
        $display("PASS: MUL 5 x 3 -> reg4 = 15");
        $finish;
    end
endmodule
