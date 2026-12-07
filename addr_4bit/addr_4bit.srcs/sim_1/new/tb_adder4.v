`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 2026/10/12 00:18:01
// Design Name: 
// Module Name: tb_adder4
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


module tb_adder4;
reg [3:0]i;
reg [3:0]j;
wire [4:0]s;
adder4 H(.a(i),.b(j),.sum(s));
initial begin
i=4'b0100;
j=4'b1000;
#10;

i=4'd3;
j=4'd5;
#20;
$finish;

end
endmodule
