#!/bin/bash
# bug_hunt.sh : put known bugs into a copy of the APB3 slave and check that
# the verification environment catches each one.
#   usage: scripts/bug_hunt.sh [questa|icarus]
# Each bug is run with every directed test + 3 random seeds, for WAIT=0 and WAIT=2.
SIM=${1:-questa}
TB="tb/apb_master.v tb/apb_monitor.v tb/scoreboard.v tb/apb_checker.v tb/apb_coverage.v tb/tb_top.v"
TESTS="reset_values write_read ro_write bad_addr unaligned back2back"
SEEDS="1 2 3"
D=logs/bugs; mkdir -p $D

build() {   # $1 = WAIT
  if [ "$SIM" = icarus ]; then iverilog -g2001 -I. -P tb_top.WAIT=$1 -o $D/sim_w$1 $D/bug.v $TB
  else rm -rf $D/work; vlib $D/work >/dev/null; vlog -work $D/work +incdir+. $D/bug.v $TB >/dev/null; fi
}
run() {     # $1 = WAIT, $2 = plusargs
  if [ "$SIM" = icarus ]; then vvp -n $D/sim_w$1 $2 +TIMEOUT=20000
  else vsim -c -lib $D/work -gWAIT=$1 tb_top $2 +TIMEOUT=20000 -do "run -all; quit -f"; fi
}

bug() {     # $1 = name, $2 = sed expression
  sed "$2" rtl/apb3_regs.v > $D/bug.v
  if cmp -s $D/bug.v rtl/apb3_regs.v; then echo "!! bug '$1' was not applied"; return; fi
  fail=0; sb=0; ck=0; to=0
  for w in 0 2; do
    build $w || return
    for p in $(for t in $TESTS; do echo "+TEST=$t"; done; for s in $SEEDS; do echo "+TEST=random+SEED=$s"; done); do
      out=$(run $w "$(echo $p | sed 's/+SEED/ +SEED/')")
      grep -q "TEST FAILED" <<< "$out" && fail=$((fail+1))
      grep -q "SCOREBOARD MISMATCH" <<< "$out" && sb=$((sb+1))
      grep -q "ASSERTION" <<< "$out" && ck=$((ck+1))
      grep -q "TIMEOUT" <<< "$out" && to=$((to+1))
    done
  done
  [ $fail -gt 0 ] && v=CAUGHT || v=MISSED
  printf "%-36s %-7s failing runs %2d/18   scoreboard %2d   checker %2d   timeout %2d\n" "$1" $v $fail $sb $ck $to
}

echo "Bug hunt with $SIM (6 directed tests + 3 random seeds, WAIT = 0 and 2)"
bug "write in SETUP phase (no PENABLE)"   's/wire wr_en = access \&\& pready \&\& pwrite \&\& !error;/wire wr_en = psel \&\& pwrite \&\& !error;/'
bug "PSLVERR for the whole ACCESS phase"  's/assign pslverr = access \&\& pready \&\& error;/assign pslverr = access \&\& error;/'
bug "read-only ID register is writable"   's/wire ro_write  = pwrite \&\& (paddr\[3:2\] == 2.d3);/wire ro_write  = 1'"'"'b0;/'
bug "unaligned address not detected"      's/wire aligned   = (paddr\[1:0\] == 2.b00);/wire aligned   = 1'"'"'b1;/'
bug "unmapped address aliases a register" 's/wire mapped    = (paddr < 8.h10);/wire mapped    = 1'"'"'b1;/'
bug "DATA and SCRATCH swapped on read"    's/        2.d1: prdata = data;/        2'"'"'d1: prdata = scratch;/'
bug "wrong reset value of DATA"           's/      data    <= 32.h0;/      data    <= 32'"'"'h1;/'
bug "write happens even on error"         's/wire wr_en = access \&\& pready \&\& pwrite \&\& !error;/wire wr_en = access \&\& pready \&\& pwrite;/'
bug "PREADY never comes"                  's/assign pready  = (wait_cnt == WAIT_STATES);/assign pready  = 1'"'"'b0;/'
bug "byte 3 of CTRL not written"          's/        2.d0: ctrl    <= pwdata;/        2'"'"'d0: ctrl    <= {ctrl[31:24], pwdata[23:0]};/'
bug "write ignores PREADY (early write)"  's/wire wr_en = access \&\& pready \&\& pwrite \&\& !error;/wire wr_en = access \&\& pwrite \&\& !error;/'
rm -rf $D
