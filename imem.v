// =============================================================================
//  imem.v  -  Instruction ROM (word addressed), loaded from a hex file
// =============================================================================
module imem #(
    parameter ADDR_W = 8,                 // 2**ADDR_W words
    parameter INIT_FILE = "program.hex"
)(
    input  wire [15:0] addr,
    output wire [15:0] instr
);
    reg [15:0] mem [0:(1<<ADDR_W)-1];
    integer i;

    initial begin
        for (i = 0; i < (1<<ADDR_W); i = i + 1) mem[i] = 16'h0000;  // NOP
        $readmemh(INIT_FILE, mem);
    end

    assign instr = mem[addr[ADDR_W-1:0]];
endmodule
