`timescale 1ns / 1ps

// Input must already be synchronized to clk. Both edges need STABLE_CYCLES.
module button_debounce #(
    parameter integer STABLE_CYCLES = 10000
)(
    input wire clk,
    input wire rst,
    input wire button_sync,
    output reg pressed = 1'b0
);
    localparam integer WIDTH = (STABLE_CYCLES < 2) ? 1 : $clog2(STABLE_CYCLES);
    reg [WIDTH-1:0] count = 0;
    reg stable = 1'b0;

    always @(posedge clk) begin
        pressed <= 1'b0;
        if (rst) begin
            count <= 0;
            stable <= 1'b0;
        end else if (button_sync == stable) begin
            count <= 0;
        end else if (count == STABLE_CYCLES - 1) begin
            count <= 0;
            stable <= button_sync;
            pressed <= button_sync;
        end else begin
            count <= count + 1'b1;
        end
    end
endmodule
