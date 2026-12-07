`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 2026/10/13 12:36:13
// Design Name: 
// Module Name: regfile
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


module regfile(
input wire clk,
input wire rst,
input wire we,      //写使能

input wire[4:0] read1,
input wire[4:0] read2,
input wire[4:0] write,
input wire[31:0] write_data,

output wire[31:0] read_data1,
output wire[31:0] read_data2
    );
    reg [31:0] regs[0:31];
    integer i;
    always @(posedge clk)begin
        if(rst)begin 
        for(i=0;i<32;i=i+1)
            regs[i]<=32'b0;
        end else if(we&&write!=5'b0)begin
            regs[write]<=write_data;
        end    
    end
    assign read_data1=(read1==5'b0)?32'b0:regs[read1];
    assign read_data2=(read2==5'b0)?32'b0:regs[read2];
endmodule
