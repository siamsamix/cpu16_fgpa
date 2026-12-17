// =============================================================================
//  alu.v  -  16-bit combinational ALU
// =============================================================================
`include "cpu16_defs.vh"

module alu (
    input  wire [15:0] a,
    input  wire [15:0] b,
    input  wire [2:0]  op,
    output reg  [15:0] y,
    output wire        zero
);
    always @(*) begin
        case (op)
            `ALU_ADD: y = a + b;
            `ALU_SUB: y = a - b;
            `ALU_AND: y = a & b;
            `ALU_OR : y = a | b;
            `ALU_XOR: y = a ^ b;
            `ALU_SLL: y = a << b[3:0];
            `ALU_SRL: y = a >> b[3:0];
            `ALU_SLT: y = ($signed(a) < $signed(b)) ? 16'd1 : 16'd0;
            default : y = 16'h0000;
        endcase
    end

    assign zero = (y == 16'h0000);
endmodule
