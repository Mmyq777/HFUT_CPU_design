`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 2026/10/14 22:06:47
// Design Name: 
// Module Name: imem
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


module imem(
input wire[31:0] pc,
output  wire[31:0] instruction
    );
    reg [31:0] mem[0:255];
    initial begin
    $readmemh("program.mem",mem);
end    
    assign instruction=mem[pc[9:2]];
    
endmodule
