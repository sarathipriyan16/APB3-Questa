# wave.do : waveform layout for "make gui"
onerror {resume}
add wave -noupdate -divider {Clock / reset}
add wave -noupdate /tb_top/pclk
add wave -noupdate /tb_top/presetn
add wave -noupdate -divider {APB3 bus: master -> slave}
add wave -noupdate /tb_top/psel
add wave -noupdate /tb_top/penable
add wave -noupdate /tb_top/pwrite
add wave -noupdate -radix hexadecimal /tb_top/paddr
add wave -noupdate -radix hexadecimal /tb_top/pwdata
add wave -noupdate -divider {APB3 bus: slave -> master}
add wave -noupdate /tb_top/pready
add wave -noupdate /tb_top/pslverr
add wave -noupdate -radix hexadecimal /tb_top/prdata
add wave -noupdate -divider {Inside the slave}
add wave -noupdate -radix unsigned /tb_top/dut/wait_cnt
add wave -noupdate /tb_top/dut/error
add wave -noupdate /tb_top/dut/wr_en
add wave -noupdate -radix hexadecimal /tb_top/dut/ctrl
add wave -noupdate -radix hexadecimal /tb_top/dut/data
add wave -noupdate -radix hexadecimal /tb_top/dut/scratch
add wave -noupdate -divider {Testbench status}
add wave -noupdate -radix unsigned /tb_top/mon/transfers
add wave -noupdate -radix unsigned /tb_top/sb/mismatches
add wave -noupdate -radix unsigned /tb_top/chk/fails
configure wave -namecolwidth 190 -valuecolwidth 90 -timelineunits ns
update
run -all
wave zoom range 0ns 600ns
