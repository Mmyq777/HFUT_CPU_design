`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 2026/10/14 11:22:11
// Design Name: 
// Module Name: PC
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////


module PC(
input clk,
input rst,
input wire[31:0]next_pc,
output reg[31:0]pc
    );
    always @(posedge clk)
    begin
    if(rst)begin
    pc<=32'b0;
    end else 
    pc<=next_pc;
    end
endmodule
