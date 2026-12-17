// =============================================================================
//  cpu16_defs.vh  -  Shared constants for the 16-bit CPU
// =============================================================================
`ifndef CPU16_DEFS_VH
`define CPU16_DEFS_VH

// ---- Opcodes : instr[15:12] --------------------------------------------------
`define OP_RTYPE 4'h0   // ADD/SUB/AND/OR/XOR/SLL/SRL/SLT  (funct = instr[2:0])
`define OP_ADDI  4'h1   // rd = rs1 + sext(imm6)
`define OP_LDI   4'h2   // rd = zext(imm8)
`define OP_LUI   4'h3   // rd = {imm8, rd[7:0]}
`define OP_LW    4'h4   // rd = MEM[rs1 + sext(imm6)]
`define OP_SW    4'h5   // MEM[rs1 + sext(imm6)] = rt        (rt = instr[11:9])
`define OP_BEQ   4'h6   // if (ra == rb) PC = PC+1+sext(imm6) (ra=[11:9], rb=[8:6])
`define OP_BNE   4'h7   // if (ra != rb) PC = PC+1+sext(imm6)
`define OP_JMP   4'h8   // PC = addr12
`define OP_JAL   4'h9   // R7 = PC+1 ; PC = addr12
`define OP_JR    4'hA   // PC = rs1
`define OP_ANDI  4'hB   // rd = rs1 & sext(imm6)
`define OP_ORI   4'hC   // rd = rs1 | sext(imm6)
`define OP_SLTI  4'hD   // rd = (rs1 < sext(imm6)) signed
`define OP_HALT  4'hF   // stop fetching

// ---- ALU operations (identical to the R-type funct field) --------------------
`define ALU_ADD 3'b000
`define ALU_SUB 3'b001
`define ALU_AND 3'b010
`define ALU_OR  3'b011
`define ALU_XOR 3'b100
`define ALU_SLL 3'b101
`define ALU_SRL 3'b110
`define ALU_SLT 3'b111

// ---- Write-back source select -----------------------------------------------
`define WB_ALU 3'd0
`define WB_MEM 3'd1
`define WB_PC  3'd2     // PC+1 (link address for JAL)
`define WB_LDI 3'd3     // zero-extended imm8
`define WB_LUI 3'd4     // {imm8, old rd[7:0]}

`endif
