`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 2026/10/13 08:21:34
// Design Name: 
// Module Name: alu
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


module alu(
input wire[31:0]a,   //a来自rs源寄存器或者是移位指令中shamt字段（shamt要经过0扩展）
input wire[31:0]b,   //b来自rt目标寄存器或者是由16位立即数扩展成32位而来
input wire[3:0]control,
output reg[31:0]s,
output wire zero,
output wire overflow
    );
always @(*)begin
    case(control) 
    4'b0000:s=a+b;
    4'b0001:s=a-b;
    4'b0010:s=a&b;
    4'b0011:s=a|b;
    4'b0100:s=a^b;
    4'b0101:s=~(a|b);
    4'b0110:s=($signed(a)<$signed(b))?32'd1:32'd0;
    4'b0111:s=(a<b)?32'd1:32'd0;
    
    //a作为偏移量，b作为待移数据
    4'b1000:s=b<<a[4:0];
    4'b1001:s=b>>a[4:0];
    4'b1010:s=$signed(b)>>>a[4:0];
    default:s=32'b0;
    endcase
   end   
   assign zero=(s==32'b0);
   assign overflow =
    (control ==4'b0000) ?
        (~(a[31] ^ b[31]) & (s[31] ^ a[31])) :      //同号相加溢出
    (control == 4'b0001) ?
        ((a[31] ^ b[31]) & (s[31] ^ a[31])) :       //异号相减溢出
    1'b0;
endmodule











