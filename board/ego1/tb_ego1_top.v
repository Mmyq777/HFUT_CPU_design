`timescale 1ns / 1ps
module tb_ego1_top;
    reg clk = 0;
    always #5 clk = ~clk;
    reg step = 0, reset = 0;
    reg [3:0] sw = 0;
    wire [15:0] led;
    integer checks = 0;
    ego1_top #(.CLOCK_HALF_PERIOD(2), .DEBOUNCE_CYCLES(3), .AUTO_CYCLES(40)) dut (
        .clk_100mhz(clk), .btn_step(step), .btn_reset(reset), .sw(sw), .led(led)
    );
    task ticks;
        input integer n;
        integer i;
        begin
            for (i = 0; i < n; i = i + 1) begin
                @(posedge dut.cpu_clk); #1;
            end
        end
    endtask
    task check;
        input [31:0] actual, expected;
        input [8*80-1:0] label;
        begin
            if (actual !== expected) begin
                $display("FAIL: %0s actual=%h expected=%h", label, actual, expected);
                $fatal(1);
            end
            checks = checks + 1;
        end
    endtask
    task press;
        begin
            @(negedge dut.cpu_clk); step = 1; ticks(2);
            @(negedge dut.cpu_clk); step = 0; ticks(2);
            @(negedge dut.cpu_clk); step = 1; ticks(16);
            @(negedge dut.cpu_clk); step = 0; ticks(12);
        end
    endtask
    task do_reset;
        begin
            @(negedge dut.cpu_clk); reset = 1; ticks(8);
            @(negedge dut.cpu_clk); reset = 0; ticks(8);
        end
    endtask
    initial begin
        ticks(24);
        check(dut.pc, 0, "power-on reset and initial pause");
        ticks(40);
        check(dut.pc, 0, "paused PC");
        press;
        check(dut.pc, 4, "one bouncing press executes exactly one instruction");
        check(dut.u_cpu.u_regfile.regs[1], 5, "addi r1 = 5");
        check(dut.instruction_count, 1, "single-step count");
        @(negedge dut.cpu_clk); step = 1; ticks(40);
        check(dut.pc, 8, "long press executes once");
        check(dut.u_cpu.u_regfile.regs[2], 3, "addi r2 = 3");
        @(negedge dut.cpu_clk); step = 0; ticks(12);
        press;
        check(dut.pc, 12, "add PC");
        check(dut.u_cpu.u_regfile.regs[3], 8, "add r3 = 8");
        sw = 4'b0010; ticks(4);
        check(led, 8, "LED writeback result");
        press;
        check(dut.pc, 12, "jump loop");
        check(led, 8, "jump retains last writeback");
        sw = 4'b0110; ticks(4);
        check(led, (3 << 11) | 4, "LED register number and instruction count");
        sw = 4'b0100; ticks(4);
        check(led, 3, "instruction low half");
        sw = 4'b1100; ticks(4);
        check(led, 'h0800, "instruction high half");
        sw = 0; do_reset;
        check(dut.pc, 0, "button reset PC");
        check(dut.u_cpu.u_regfile.regs[3], 0, "button reset registers");

        // A paused store must not write, either before or after its single step.
        @(negedge dut.cpu_clk);
        dut.u_cpu.u_imem.mem[0] = 32'hac010000; // sw r1,0(r0)
        dut.u_cpu.u_regfile.regs[1] = 32'h12345678;
        dut.u_cpu.u_dmem.mem[0] = 32'hdeadbeef;
        ticks(12);
        check(dut.u_cpu.u_dmem.mem[0], 'hdeadbeef, "paused store has no side effects");
        press;
        check(dut.u_cpu.u_dmem.mem[0], 'h12345678, "single-step store writes once");
        check(dut.pc, 4, "store advances PC");
        @(negedge dut.cpu_clk);
        dut.u_cpu.u_regfile.regs[2] = 32'habcd;
        ticks(12);
        check(dut.u_cpu.u_regfile.regs[2], 'habcd, "paused addi does not write register");
        dut.u_cpu.u_imem.mem[0] = 32'h20010005;
        do_reset;
        sw = 1;
        ticks(170);
        check(dut.pc, 12, "automatic execution reaches jump loop");
        check(dut.u_cpu.u_regfile.regs[3], 8, "automatic result");
        sw = 0; ticks(4);
        begin : pause_auto
            reg [10:0] saved_count;
            saved_count = dut.instruction_count;
            ticks(80);
            check(dut.instruction_count, saved_count, "automatic execution pauses");
        end
        $display("EGO1 BOARD TESTS PASSED: %0d checks", checks);
        $finish;
    end
    initial begin
        #1000000;
        $fatal(1, "Timeout");
    end
endmodule
