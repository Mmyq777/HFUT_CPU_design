`timescale 1ns / 1ps

module tb_mul_wait;
    reg clk = 0;
    reg rst = 1;
    reg cpu_ce = 1;
    always #5 clk = ~clk;

    wire [31:0] pc, instruction, wb_data;
    wire wb_we;
    wire [4:0] wb_addr;
    cpu_top #(.USE_CLOCK_ENABLE(1)) dut (
        .clk(clk), .rst(rst), .cpu_ce(cpu_ce),
        .debug_pc(pc), .debug_instruction(instruction),
        .debug_reg_we(wb_we), .debug_reg_addr(wb_addr), .debug_reg_data(wb_data)
    );

    wire mul_present = dut.mul_present;
    wire mul_wait = dut.mul_wait;
    wire [31:0] reg4 = dut.u_regfile.regs[4];
    integer mul_writes = 0;
    always @(posedge clk) begin
        if (wb_we && wb_addr == 5'd4)
            mul_writes <= mul_writes + 1;
    end

    task check_held;
        begin
            if (pc !== 32'h8 || wb_we !== 1'b0 || reg4 !== 32'd0)
                $fatal(1, "Expected MUL to hold: PC=%h wb_we=%b reg4=%d", pc, wb_we, reg4);
        end
    endtask

    initial begin
        // Simulate an unavailable multiplier, then expose the real RM's ready signal.
        force dut.mul_present = 1'b0;
        @(negedge clk);
        rst = 0;
        repeat (2) @(negedge clk);
        if (instruction !== 32'h70222002 ||
            dut.u_regfile.regs[1] !== 32'd5 || dut.u_regfile.regs[2] !== 32'd3)
            $fatal(1, "The two setup instructions must execute before MUL");

        repeat (3) begin
            @(negedge clk);
            check_held;
            if (mul_wait !== 1'b1)
                $fatal(1, "MUL must wait while the multiplier is unavailable");
        end
        $display("PASS: MUL held for three clock edges, PC=0x08, reg4=0");

        cpu_ce = 0;
        release dut.mul_present;
        @(negedge clk);
        check_held;
        if (mul_present !== 1'b1 || mul_wait !== 1'b0)
            $fatal(1, "Expected the real multiplier to be ready");
        $display("PASS: ready multiplier still waits for board cpu_ce");

        cpu_ce = 1;
        @(negedge clk);
        if (pc !== 32'hc || reg4 !== 32'd15 || mul_writes !== 1)
            $fatal(1, "Expected one MUL write: PC=%h reg4=%d writes=%d", pc, reg4, mul_writes);
        repeat (2) @(negedge clk);
        if (reg4 !== 32'd15 || mul_writes !== 1)
            $fatal(1, "MUL writeback must occur exactly once");
        $display("PASS: MUL resumed once, PC=0x0c, reg4=15");
        $finish;
    end
endmodule
