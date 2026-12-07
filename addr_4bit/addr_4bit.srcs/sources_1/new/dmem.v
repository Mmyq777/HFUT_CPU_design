`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 2026/10/14 22:59:07
// Design Name: 
// Module Name: dmem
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


module dmem(
input clk,

input wire[3:0] byte_we,
input wire re,

input wire[31:0] ad,
input wire[31:0] wdata,

output wire[31:0] rdata
    );
    reg [31:0] mem[0:1023];
    always @(posedge clk)begin
    if(byte_we)begin
    case(byte_we)
    //sb
    4'b0001: mem[ad[11:2]][7:0]<=wdata[7:0];
    4'b0010: mem[ad[11:2]][15:8]<=wdata[7:0];
    4'b0100: mem[ad[11:2]][23:16]<=wdata[7:0];
    4'b1000: mem[ad[11:2]][31:24]<=wdata[7:0];
    //sh
    4'b1100: mem[ad[11:2]][31:16]<=wdata[15:0];
    4'b0011: mem[ad[11:2]][15:0]<=wdata[15:0];
    //sw
    4'b1111: mem[ad[11:2]]<=wdata;
    
    endcase
    end
    
    end
    assign rdata=re?mem[ad[11:2]]:32'd0;
endmodule
