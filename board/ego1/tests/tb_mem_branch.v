`timescale 1ns / 1ps

// Use with the 17-word sw/lw/beq/bne program supplied in the walkthrough.
// Add this file as a Simulation Source and select tb_mem_branch as top.
module tb_mem_branch;
    reg clk = 1'b0;
    reg rst = 1'b1;
    wire [31:0] pc, instruction;
    integer checks = 0;
    always #5 clk = ~clk;

    cpu_top uut (
        .clk(clk), .rst(rst), .cpu_ce(1'b1),
        .debug_pc(pc), .debug_instruction(instruction)
    );

    task check32;
        input [31:0] actual, expected;
        input [8*72-1:0] label;
        begin
            if (actual !== expected) begin
                $display("[FAIL] %0s expected=%h actual=%h PC=%h", label, expected, actual, pc);
                $fatal(1);
            end
            checks = checks + 1;
            $display("[PASS] %0s = %h", label, actual);
        end
    endtask

    task step;
        input [31:0] expected_pc;
        begin
            @(posedge clk); #1;
            check32(pc, expected_pc, "PC after instruction");
        end
    endtask

    initial begin
        repeat (2) @(posedge clk);
        @(negedge clk); rst = 1'b0;
        #1;
        check32(pc, 32'h00, "Reset PC");
        step(32'h04); check32(uut.u_regfile.regs[1], 5, "addi r1");
        step(32'h08); check32(uut.u_regfile.regs[2], 3, "addi r2");
        step(32'h0c); check32(uut.u_dmem.mem[0], 5, "sw at address 0");
        step(32'h10); check32(uut.u_dmem.mem[1], 3, "sw at address 4");
        step(32'h14); check32(uut.u_regfile.regs[3], 5, "lw at address 0");
        step(32'h18); check32(uut.u_regfile.regs[4], 3, "lw at address 4");
        step(32'h1c); // bne r1,r3: equal, not taken
        step(32'h20); // bne r2,r4: equal, not taken
        step(32'h24); // beq r3,r4: different, not taken
        step(32'h2c); // beq r1,r3: equal, taken
        step(32'h34); // bne r3,r4: different, taken
        step(32'h38); check32(uut.u_regfile.regs[5], 32'h55aa, "Success signature");
        repeat (2) step(32'h38);
        check32(uut.u_regfile.regs[0], 0, "Zero register");
        $display("MEMORY AND BRANCH TEST PASSED: %0d checks", checks);
        $finish;
    end

    initial begin
        #2000;
        $fatal(1, "Timeout: memory/branch program did not complete");
    end
endmodule
