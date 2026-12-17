// =============================================================================
//  control.v  -  Main decoder: opcode -> datapath control signals
// =============================================================================
`include "cpu16_defs.vh"

module control (
    input  wire [3:0] opcode,
    input  wire [2:0] funct,
    output reg        reg_write,   // write the register file
    output reg  [2:0] wb_sel,      // write-back source
    output reg        alu_src,     // 0: ALU B = reg B, 1: ALU B = sext(imm6)
    output reg  [2:0] alu_op,
    output reg        mem_write,
    output reg        branch_eq,
    output reg        branch_ne,
    output reg        jump,        // absolute jump to addr12
    output reg        jump_reg,    // jump to rs1
    output reg        link,        // destination register = R7
    output reg        rb_is_rd,    // read port B address comes from instr[11:9]
    output reg        halt
);
    always @(*) begin
        // ---- safe defaults (acts as a NOP) ----
        reg_write = 1'b0;
        wb_sel    = `WB_ALU;
        alu_src   = 1'b0;
        alu_op    = `ALU_ADD;
        mem_write = 1'b0;
        branch_eq = 1'b0;
        branch_ne = 1'b0;
        jump      = 1'b0;
        jump_reg  = 1'b0;
        link      = 1'b0;
        rb_is_rd  = 1'b0;
        halt      = 1'b0;

        case (opcode)
            `OP_RTYPE: begin reg_write = 1; alu_op = funct; end
            `OP_ADDI : begin reg_write = 1; alu_src = 1; alu_op = `ALU_ADD; end
            `OP_ANDI : begin reg_write = 1; alu_src = 1; alu_op = `ALU_AND; end
            `OP_ORI  : begin reg_write = 1; alu_src = 1; alu_op = `ALU_OR;  end
            `OP_SLTI : begin reg_write = 1; alu_src = 1; alu_op = `ALU_SLT; end
            `OP_LDI  : begin reg_write = 1; wb_sel = `WB_LDI; end
            `OP_LUI  : begin reg_write = 1; wb_sel = `WB_LUI; rb_is_rd = 1; end
            `OP_LW   : begin reg_write = 1; wb_sel = `WB_MEM; alu_src = 1; alu_op = `ALU_ADD; end
            `OP_SW   : begin mem_write = 1; alu_src = 1; alu_op = `ALU_ADD; rb_is_rd = 1; end
            `OP_BEQ  : begin branch_eq = 1; alu_op = `ALU_SUB; rb_is_rd = 1; end
            `OP_BNE  : begin branch_ne = 1; alu_op = `ALU_SUB; rb_is_rd = 1; end
            `OP_JMP  : begin jump = 1; end
            `OP_JAL  : begin jump = 1; reg_write = 1; link = 1; wb_sel = `WB_PC; end
            `OP_JR   : begin jump_reg = 1; end
            `OP_HALT : begin halt = 1; end
            default  : ;  // undefined opcode -> NOP
        endcase
    end
endmodule
