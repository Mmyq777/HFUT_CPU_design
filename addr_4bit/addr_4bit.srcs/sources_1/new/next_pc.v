`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 2026/10/14 12:00:59
// Design Name: 
// Module Name: next_pc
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


module next_pc(
input wire[1:0] PCsrc,

input wire[31:0] pc_plus4,
input wire[31:0] b_ad,
input wire[31:0] j_ad,
input wire[31:0] jr_ad,

output reg[31:0] next_pc
    );
    always @(*)begin
    case(PCsrc)
    2'b00: next_pc=pc_plus4;
    2'b01: next_pc=b_ad;
    2'b10: next_pc=j_ad;
    2'b11: next_pc=jr_ad;
    default: next_pc = 32'b0;
    endcase
    end
endmodule
