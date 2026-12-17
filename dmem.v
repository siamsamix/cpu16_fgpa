// =============================================================================
//  dmem.v  -  Data RAM (word addressed): async read, synchronous write
// =============================================================================
module dmem #(
    parameter ADDR_W = 8
)(
    input  wire        clk,
    input  wire        we,
    input  wire [15:0] addr,
    input  wire [15:0] wdata,
    output wire [15:0] rdata
);
    reg [15:0] mem [0:(1<<ADDR_W)-1];
    integer i;

    initial begin
        for (i = 0; i < (1<<ADDR_W); i = i + 1) mem[i] = 16'h0000;
    end

    always @(posedge clk) begin
        if (we) mem[addr[ADDR_W-1:0]] <= wdata;
    end

    assign rdata = mem[addr[ADDR_W-1:0]];
endmodule
