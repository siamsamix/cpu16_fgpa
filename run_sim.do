# =============================================================================
#  run_sim.do  -  Compile, simulate and show waves in the Questa GUI
#
#  In the Questa Transcript window:
#      cd C:/path/to/cpu16        ;# folder that contains program.hex
#      do run_sim.do
# =============================================================================
quit -sim
if {[file exists work]} { vdel -lib work -all }
vlib work
vmap work work

# ---- compile (design first, testbench last) ----
vlog +incdir+. alu.v regfile.v imem.v dmem.v control.v cpu16.v tb_cpu16.v

# ---- elaborate; +acc keeps every signal visible for the wave window ----
# add  -gTRACE=1  to print every executed instruction
vsim -voptargs=+acc work.tb_cpu16

# ---- waves ----
add wave -divider "Clock / Reset"
add wave -label clk    /tb_cpu16/clk
add wave -label rst    /tb_cpu16/rst
add wave -label halted /tb_cpu16/halted

add wave -divider "Fetch"
add wave -radix hex -label PC     /tb_cpu16/dut/pc
add wave -radix hex -label INSTR  /tb_cpu16/dut/instr
add wave -radix hex -label opcode /tb_cpu16/dut/opcode

add wave -divider "Control signals"
add wave /tb_cpu16/dut/reg_write
add wave /tb_cpu16/dut/mem_write
add wave /tb_cpu16/dut/branch_eq
add wave /tb_cpu16/dut/branch_ne
add wave /tb_cpu16/dut/jump
add wave /tb_cpu16/dut/jump_reg
add wave -radix unsigned /tb_cpu16/dut/wb_sel
add wave -radix unsigned /tb_cpu16/dut/alu_op

add wave -divider "Datapath"
add wave -radix hex /tb_cpu16/dut/ra_data
add wave -radix hex /tb_cpu16/dut/rb_data
add wave -radix hex /tb_cpu16/dut/alu_y
add wave            /tb_cpu16/dut/zero
add wave -radix hex /tb_cpu16/dut/wb_data

add wave -divider "Register file (R0..R7)"
add wave -radix hex /tb_cpu16/dut/u_rf/regs

add wave -divider "Data memory"
add wave -radix hex /tb_cpu16/dut/u_dmem/mem

# ---- run until the testbench calls $stop ----
run -all
wave zoom full
