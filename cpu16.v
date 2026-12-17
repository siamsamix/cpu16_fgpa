// =============================================================================
//  cpu16.v  -  Single-cycle 16-bit RISC CPU (Harvard architecture)
//
//  Instruction formats (all 16 bits):
//    R : [15:12] op=0 | [11:9] rd  | [8:6] rs1 | [5:3] rs2 | [2:0] funct
//    I : [15:12] op   | [11:9] rd  | [8:6] rs1 | [5:0] imm6 (signed)
//    L : [15:12] op   | [11:9] rd  | [8]  0    | [7:0] imm8
//    J : [15:12] op   | [11:0] addr12
// =============================================================================
`include "cpu16_defs.vh"

module cpu16 #(
    parameter PROGRAM = "program.hex"
)(
    input  wire clk,
    input  wire rst,       // synchronous, active high
    output wire halted     // high once a HALT instruction is reached
);
    // ------------------------------------------------------------ Fetch ------
    reg  [15:0] pc;
    wire [15:0] pc_plus1;
    wire [15:0] pc_next;
    wire [15:0] instr;

    initial pc = 16'h0000;

    imem #(.ADDR_W(8), .INIT_FILE(PROGRAM)) u_imem (
        .addr (pc),
        .instr(instr)
    );

    assign pc_plus1 = pc + 16'd1;

    // ----------------------------------------------------------- Decode ------
    wire [3:0]  opcode = instr[15:12];
    wire [2:0]  rd_f   = instr[11:9];
    wire [2:0]  rs1_f  = instr[8:6];
    wire [2:0]  rs2_f  = instr[5:3];
    wire [2:0]  funct  = instr[2:0];
    wire [15:0] imm6_sext = {{10{instr[5]}}, instr[5:0]};

    wire        reg_write, alu_src, mem_write, branch_eq, branch_ne;
    wire        jump, jump_reg, link, rb_is_rd, halt;
    wire [2:0]  wb_sel, alu_op;

    control u_ctrl (
        .opcode(opcode), .funct(funct),
        .reg_write(reg_write), .wb_sel(wb_sel), .alu_src(alu_src),
        .alu_op(alu_op), .mem_write(mem_write),
        .branch_eq(branch_eq), .branch_ne(branch_ne),
        .jump(jump), .jump_reg(jump_reg), .link(link),
        .rb_is_rd(rb_is_rd), .halt(halt)
    );

    assign halted = halt;

    // ------------------------------------------------- Register file --------
    wire [15:0] ra_data, rb_data;
    wire [2:0]  rb_addr = rb_is_rd ? rd_f : rs2_f;
    wire [2:0]  wr_addr = link     ? 3'd7 : rd_f;
    reg  [15:0] wb_data;

    regfile u_rf (
        .clk   (clk),
        .we    (reg_write & ~rst),
        .waddr (wr_addr),
        .wdata (wb_data),
        .raddr1(rs1_f),
        .raddr2(rb_addr),
        .rdata1(ra_data),
        .rdata2(rb_data)
    );

    // -------------------------------------------------------- Execute -------
    wire [15:0] alu_b = alu_src ? imm6_sext : rb_data;
    wire [15:0] alu_y;
    wire        zero;

    alu u_alu (
        .a(ra_data), .b(alu_b), .op(alu_op), .y(alu_y), .zero(zero)
    );

    // ----------------------------------------------------------- Memory -----
    wire [15:0] dmem_rdata;

    dmem #(.ADDR_W(8)) u_dmem (
        .clk  (clk),
        .we   (mem_write & ~rst),
        .addr (alu_y),
        .wdata(rb_data),
        .rdata(dmem_rdata)
    );

    // -------------------------------------------------------- Write-back ----
    always @(*) begin
        case (wb_sel)
            `WB_ALU: wb_data = alu_y;
            `WB_MEM: wb_data = dmem_rdata;
            `WB_PC : wb_data = pc_plus1;
            `WB_LDI: wb_data = {8'h00, instr[7:0]};
            `WB_LUI: wb_data = {instr[7:0], rb_data[7:0]};
            default: wb_data = alu_y;
        endcase
    end

    // ------------------------------------------------------- Next PC --------
    wire take_branch = (branch_eq & zero) | (branch_ne & ~zero);

    assign pc_next = halt        ? pc                        :
                     jump_reg    ? ra_data                   :
                     jump        ? {4'h0, instr[11:0]}       :
                     take_branch ? (pc_plus1 + imm6_sext)    :
                                   pc_plus1;

    always @(posedge clk) begin
        if (rst) pc <= 16'h0000;
        else     pc <= pc_next;
    end
endmodule
