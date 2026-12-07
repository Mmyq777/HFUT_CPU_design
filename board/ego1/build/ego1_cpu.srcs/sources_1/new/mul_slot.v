`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 2026/12/06 18:58:46
// Design Name: 
// Module Name: mul_slot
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


module mul_slot(
input wire[31:0]a,
input wire[31:0]b,
output wire[31:0]result,
output wire present
    );
    assign result=32'd0;
    assign present=1'b0;
endmodule
