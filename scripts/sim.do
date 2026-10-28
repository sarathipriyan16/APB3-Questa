# sim.do : run from the QuestaSim GUI without make (Windows lab PCs)
#   In the QuestaSim Transcript window:
#     cd C:/path/to/apb3_questa
#     do scripts/sim.do
# Change TEST and WAIT below.
set TEST write_read
set WAIT 2

if {[file exists work]} { vdel -lib work -all }
vlib work
file mkdir logs
vlog +cover=bcestf rtl/apb3_regs.v
vlog +incdir+. tb/apb_master.v tb/apb_monitor.v tb/scoreboard.v tb/apb_checker.v tb/apb_coverage.v tb/tb_top.v
vsim -voptargs=+acc -coverage -onfinish stop -gWAIT=$WAIT work.tb_top +TEST=$TEST
do scripts/wave.do
