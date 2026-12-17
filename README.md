# cpu16 - a 16-bit single-cycle RISC CPU for Questa (Intel FPGA Edition)

Harvard architecture, 16-bit data path, 8 registers, word-addressed memories.
All code is plain Verilog-2001, so it compiles in Questa Intel FPGA Edition
(Starter or full) and other simulators.

## Files

| File | Purpose |
|---|---|
| `cpu16_defs.vh` | Opcodes, ALU ops, write-back selects (shared by all modules) |
| `alu.v` | ADD, SUB, AND, OR, XOR, SLL, SRL, SLT + zero flag |
| `regfile.v` | 8 x 16-bit registers, 2 read ports, 1 write port, R0 = 0 |
| `imem.v` / `dmem.v` | Instruction ROM (loads `program.hex`) / data RAM, 256 words each |
| `control.v` | Opcode decoder -> control signals |
| `cpu16.v` | Top level: fetch, decode, execute, memory, write-back, next-PC |
| `tb_cpu16.v` | Self-checking testbench (13 checks) |
| `asm16.py` | Small assembler: `.asm` -> `program.hex` |
| `test.asm` / `program.hex` | Test program and its assembled output |
| `run_sim.do` / `run_batch.do` | Questa scripts (GUI with waves / console only) |

## Datapath

```
        +----+   +-------+  instr   +---------+
   +--->| PC |-->| IMEM  |--------->| CONTROL |--- reg_write, alu_op, alu_src, wb_sel,
   |    +----+   +-------+    |     +---------+    mem_write, branch, jump, ...
   |      |                   v
   |    PC+1        +--------------+   ra   +-----+  alu_y  +------+ rdata
   |      |         |  REGISTER    |------->| ALU |-------->| DMEM |------+
   |      |         |  FILE (8x16) |   rb   +-----+   |     +------+      |
   |      |         +--------------+---^ (or imm6)    |                   |
   |      |               ^                           v                   v
   |      |               +------------- write-back mux (ALU / MEM / PC+1 / LDI / LUI)
   +------+-- next-PC mux: PC+1 | branch target | addr12 | rs1 | hold (HALT)
```

## Instruction set

Formats (bit 15 on the left):

```
R : | op=0 (4) | rd (3) | rs1 (3) | rs2 (3) | funct (3) |
I : | op   (4) | rd (3) | rs1 (3) | imm6 (6, signed)    |
L : | op   (4) | rd (3) | 0 (1)   | imm8 (8)            |
J : | op   (4) | addr12 (12)                            |
```

| Mnemonic | Op | Operation |
|---|---|---|
| `add/sub/and/or/xor/sll/srl/slt rd, rs1, rs2` | 0 | R-type, funct = 0..7 |
| `addi rd, rs1, imm6` | 1 | rd = rs1 + imm |
| `ldi rd, imm8` | 2 | rd = zero-extended imm8 |
| `lui rd, imm8` | 3 | rd = {imm8, rd[7:0]} |
| `lw rd, off(rs1)` | 4 | rd = MEM[rs1 + off] |
| `sw rt, off(rs1)` | 5 | MEM[rs1 + off] = rt |
| `beq ra, rb, label` | 6 | if ra == rb: PC = PC + 1 + offset (-32..31) |
| `bne ra, rb, label` | 7 | if ra != rb: PC = PC + 1 + offset |
| `jmp label` | 8 | PC = addr12 |
| `jal label` | 9 | R7 = PC + 1; PC = addr12 |
| `jr rs1` | A | PC = rs1 |
| `andi / ori / slti rd, rs1, imm6` | B / C / D | immediate is sign-extended |
| `halt` | F | stop; `halted` output goes high |

Pseudo-instructions: `nop` (= 0x0000), `mov rd, rs`, `li rd, imm16` (LDI + LUI).
`0x0000` is a NOP because writes to R0 are ignored.

## Running in Questa

**Command line / Transcript (quickest)**

1. Put all files in one folder (the simulator's working directory must contain `program.hex`).
2. Start Questa, then in the Transcript window:
   ```
   cd C:/path/to/cpu16
   do run_sim.do
   ```
3. You get waves plus a PASS/FAIL report in the Transcript. The testbench ends with `$stop`,
   so the GUI stays open.

Console only: `vsim -c -do run_batch.do`

**GUI project flow (alternative)**

1. File > New > Project, pick the folder, then Add Existing File for every `.v` file
   (`cpu16_defs.vh` just needs to be in the folder).
2. Compile > Compile All.
3. Simulate > Start Simulation, expand `work`, select `tb_cpu16`, and on the Libraries/Optimization
   tab pick *Apply full visibility to all modules (full debug mode)*. Then OK.
4. Add signals to the wave window and run with `run -all`.

## Writing your own programs

```
python3 asm16.py myprog.asm program.hex      # then re-run the simulation
vsim -gPROGRAM=myprog.hex ... work.tb_cpu16   # or point the testbench at another file
```
If you change `test.asm`, update `exp_mem` in `tb_cpu16.v` to match.

## Notes / gotchas

* `program.hex not found`? The path is relative to where `vsim` was started - `cd` into the folder first.
* A "not enough words in file" message from `$readmemh` is harmless (the rest of the ROM stays as NOPs).
* Memories use asynchronous reads, which is ideal for simulation and maps to LUT-RAM (MLABs) in
  Quartus. To use M9K block RAM you would need synchronous reads, i.e. a multi-cycle or pipelined design.

## Ideas for extending it

1. Add a carry/overflow/negative flag register and `bcs`/`blt` branches.
2. Turn it into a 2-state (fetch/execute) or 5-stage pipelined CPU with hazard handling.
3. Add a stack pointer with `push`/`pop`, or memory-mapped I/O (LEDs/switches on the DE-board).
4. Add a hardware multiplier (`mul`) using the free funct/opcode slots.
