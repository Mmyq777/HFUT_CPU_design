
module imm_ext(
    input  wire [15:0] imm,
    input  wire ExtSign,
    output wire [31:0] imm_out
);

    assign imm_out = ExtSign ?
                     {{16{imm[15]}}, imm} :
                     {16'b0, imm};

endmodule
