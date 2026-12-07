module mul_slot (
    input  wire [31:0] a,
    input  wire [31:0] b,
    output wire [31:0] result,
    output wire        present
);

    assign result  = a * b;
    assign present = 1'b1;

endmodule