// =============================================================================
//  regfile.v  -  8 x 16-bit register file, 2 async read ports, 1 sync write port
//                R0 is hard-wired to zero (writes to R0 are ignored).
// =============================================================================
module regfile (
    input  wire        clk,
    input  wire        we,
    input  wire [2:0]  waddr,
    input  wire [15:0] wdata,
    input  wire [2:0]  raddr1,
    input  wire [2:0]  raddr2,
    output wire [15:0] rdata1,
    output wire [15:0] rdata2
);
    reg [15:0] regs [0:7];
    integer i;

    initial begin
        for (i = 0; i < 8; i = i + 1) regs[i] = 16'h0000;
    end

    always @(posedge clk) begin
        if (we && (waddr != 3'd0))
            regs[waddr] <= wdata;
    end

    assign rdata1 = (raddr1 == 3'd0) ? 16'h0000 : regs[raddr1];
    assign rdata2 = (raddr2 == 3'd0) ? 16'h0000 : regs[raddr2];
endmodule
