# =============================================================================
#  run_batch.do  -  Command-line run (no GUI, prints PASS/FAIL to the console)
#      vsim -c -do run_batch.do
# =============================================================================
if {[file exists work]} { vdel -lib work -all }
vlib work
vmap work work
vlog +define+USE_FINISH +incdir+. alu.v regfile.v imem.v dmem.v control.v cpu16.v tb_cpu16.v
vsim -voptargs=+acc work.tb_cpu16
run -all
quit -f
