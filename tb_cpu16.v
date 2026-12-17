// =============================================================================
//  tb_cpu16.v  -  Self-checking testbench for cpu16
//  Runs program.hex until HALT, then compares data memory with expected values.
// =============================================================================
`timescale 1ns/1ps

module tb_cpu16;
    parameter PROGRAM    = "program.hex";
    parameter TRACE      = 0;           // 1 = print every executed instruction
    parameter NUM_CHECKS = 13;
    parameter TIMEOUT_NS = 100000;

    reg  clk;
    reg  rst;
    wire halted;

    cpu16 #(.PROGRAM(PROGRAM)) dut (
        .clk   (clk),
        .rst   (rst),
        .halted(halted)
    );

    // ---- 100 MHz clock ----
    initial clk = 1'b0;
    always #5 clk = ~clk;

    // ---- reset ----
    initial begin
        rst = 1'b1;
        repeat (2) @(negedge clk);
        rst = 1'b0;
    end

    // ---- cycle counter / optional trace ----
    integer cycles;
    initial cycles = 0;
    always @(posedge clk) begin
        if (!rst && !halted) begin
            cycles = cycles + 1;
            if (TRACE)
                $display("[%0t ns] PC=%04h  INSTR=%04h", $time, dut.pc, dut.instr);
        end
    end

    // ---- expected data-memory contents (matches test.asm) ----
    reg [15:0] exp_mem [0:NUM_CHECKS-1];
    initial begin
        exp_mem[0]  = 16'h0037;   // sum 1..10
        exp_mem[1]  = 16'h05C0;   // AND
        exp_mem[2]  = 16'hAFF3;   // OR
        exp_mem[3]  = 16'hAA33;   // XOR
        exp_mem[4]  = 16'h0060;   // SLL
        exp_mem[5]  = 16'h000C;   // SRL
        exp_mem[6]  = 16'hFFFE;   // SUB (-2)
        exp_mem[7]  = 16'h0001;   // SLT signed
        exp_mem[8]  = 16'h001C;   // JAL/JR: 7 doubled twice
        exp_mem[9]  = 16'h000F;   // array sum via LW
        exp_mem[10] = 16'h0002;   // branches
        exp_mem[11] = 16'h0001;   // SLTI
        exp_mem[12] = 16'h0000;   // R0 stays zero
    end

    task end_sim;
        begin
`ifdef USE_FINISH
            $finish;
`else
            $stop;            // keeps the Questa GUI open so you can inspect waves
`endif
        end
    endtask

    // ---- main check sequence ----
    integer i, errors;
    initial begin
        errors = 0;
        @(negedge rst);
        wait (halted === 1'b1);
        repeat (2) @(posedge clk);

        $display("");
        $display("==== CPU halted after %0d cycles ====", cycles);
        $display("Registers:");
        for (i = 0; i < 8; i = i + 1)
            $display("  R%0d = 0x%04h (%0d)", i, dut.u_rf.regs[i], $signed(dut.u_rf.regs[i]));

        $display("Data memory checks:");
        for (i = 0; i < NUM_CHECKS; i = i + 1) begin
            if (dut.u_dmem.mem[i] === exp_mem[i])
                $display("  PASS  mem[%0d] = 0x%04h", i, dut.u_dmem.mem[i]);
            else begin
                $display("  FAIL  mem[%0d] = 0x%04h, expected 0x%04h", i, dut.u_dmem.mem[i], exp_mem[i]);
                errors = errors + 1;
            end
        end

        $display("");
        if (errors == 0) $display("*** ALL %0d TESTS PASSED ***", NUM_CHECKS);
        else             $display("*** %0d TEST(S) FAILED ***", errors);
        end_sim;
    end

    // ---- watchdog ----
    initial begin
        #(TIMEOUT_NS);
        $display("*** TIMEOUT: CPU never reached HALT (check program.hex path / program) ***");
        end_sim;
    end
endmodule
