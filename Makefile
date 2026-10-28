# =====================================================================
#  Makefile : ARM AMBA APB3 slave - QuestaSim verification flow
#
#  make sim TEST=write_read WAIT=2   one test (batch mode)
#  make sim TEST=random SEED=5 N=500 random test
#  make trace TEST=back2back         print every APB transfer
#  make gui TEST=write_read WAIT=2   QuestaSim GUI with the waveform
#  make regress                      every test x WAIT 0..3 + random seeds,
#                                    PASS/FAIL table, merged coverage
#  make fcov                         merged functional coverage
#  make cov_report                   merged code coverage (text + HTML)
#  make bughunt                      insert known bugs, show what catches them
#  make icarus TEST=.. WAIT=..       same test with Icarus Verilog
#  make icarus_regress               regression with Icarus Verilog
#  make clean
#
#  tests: reset_values write_read ro_write bad_addr unaligned back2back
#         random all          (one directory each under tests/)
# =====================================================================
TEST   ?= all
WAIT   ?= 0
SEED   ?= 1
N      ?= 200
TESTS  := reset_values write_read ro_write bad_addr unaligned back2back
WAITS  ?= 0 1 2 3
SEEDS  ?= 1 2 3 4 5

RTL    := rtl/apb3_regs.v
TB     := tb/apb_master.v tb/apb_monitor.v tb/scoreboard.v tb/apb_checker.v \
          tb/apb_coverage.v tb/tb_top.v
LOG    := logs
COV    := coverage
NAME    = $(TEST)_w$(WAIT)_s$(SEED)
VSIM   := vsim -c -voptargs=+acc -coverage

.PHONY: help compile sim trace gui regress fcov cov_report bughunt \
        icarus icarus_regress icarus_bughunt clean

help:
	@sed -n '2,21p' Makefile

# ------------------------------------------------------------- compile
compile: | $(LOG) $(COV)
	@if [ ! -d work ]; then vlib work; fi
	vlog +cover=bcestf $(RTL)
	vlog +incdir+. $(TB)

# ------------------------------------------------------------- run
sim: compile
	$(VSIM) -gWAIT=$(WAIT) tb_top +TEST=$(TEST) +SEED=$(SEED) +N=$(N) \
	   -l $(LOG)/$(NAME).log \
	   -do "coverage save -onexit $(COV)/$(NAME).ucdb; run -all; quit -f"
	@grep -q "TEST PASSED" $(LOG)/$(NAME).log && echo ">>> $(NAME): PASSED" || \
	   (echo ">>> $(NAME): FAILED, see $(LOG)/$(NAME).log"; exit 1)

trace: compile
	vsim -c -voptargs=+acc -gWAIT=$(WAIT) tb_top +TEST=$(TEST) +SEED=$(SEED) +TRACE \
	   -do "run -all; quit -f"

gui: compile
	vsim -gui -voptargs=+acc -coverage -onfinish stop -gWAIT=$(WAIT) tb_top \
	   +TEST=$(TEST) +SEED=$(SEED) +N=$(N) -do scripts/wave.do

# ------------------------------------------------------------- regression
regress: compile
	@rm -f $(LOG)/fcov_*.txt $(COV)/*.ucdb $(LOG)/summary.txt
	@for w in $(WAITS); do \
	   for t in $(TESTS); do \
	     n=$${t}_w$${w}_s1; \
	     $(VSIM) -gWAIT=$$w tb_top +TEST=$$t +SEED=1 -l $(LOG)/$$n.log \
	        -do "coverage save -onexit $(COV)/$$n.ucdb; run -all; quit -f" > /dev/null; \
	     grep -q "TEST PASSED" $(LOG)/$$n.log && r=PASS || r=FAIL; \
	     printf "%-28s %s\n" $$n $$r | tee -a $(LOG)/summary.txt; \
	   done; \
	   for s in $(SEEDS); do \
	     n=random_w$${w}_s$$s; \
	     $(VSIM) -gWAIT=$$w tb_top +TEST=random +SEED=$$s +N=$(N) -l $(LOG)/$$n.log \
	        -do "coverage save -onexit $(COV)/$$n.ucdb; run -all; quit -f" > /dev/null; \
	     grep -q "TEST PASSED" $(LOG)/$$n.log && r=PASS || r=FAIL; \
	     printf "%-28s %s\n" $$n $$r | tee -a $(LOG)/summary.txt; \
	   done; \
	 done
	@echo "----------------------------------------"
	@echo "PASSED: $$(grep -c PASS $(LOG)/summary.txt)   FAILED: $$(grep -c FAIL $(LOG)/summary.txt)"
	@./scripts/fcov_merge.sh | tee $(LOG)/functional_coverage.txt
	@$(MAKE) --no-print-directory cov_report
	@! grep -q FAIL $(LOG)/summary.txt

fcov:
	@./scripts/fcov_merge.sh

cov_report:
	@rm -f $(COV)/merged.ucdb
	vcover merge $(COV)/merged.ucdb $(COV)/*.ucdb
	vcover report -summary $(COV)/merged.ucdb
	vcover report -details -output $(COV)/code_coverage.txt $(COV)/merged.ucdb
	vcover report -html -output $(COV)/html $(COV)/merged.ucdb
	@echo "text: $(COV)/code_coverage.txt   html: $(COV)/html/index.html"

bughunt:
	@./scripts/bug_hunt.sh questa

# ------------------------------------------------------------- Icarus (optional)
icarus: | $(LOG)
	iverilog -g2001 -I. -P tb_top.WAIT=$(WAIT) -o $(LOG)/sim_icarus $(RTL) $(TB)
	vvp -n $(LOG)/sim_icarus +TEST=$(TEST) +SEED=$(SEED) +N=$(N) +VCD

icarus_regress: | $(LOG)
	@rm -f $(LOG)/fcov_*.txt
	@for w in $(WAITS); do \
	   iverilog -g2001 -I. -P tb_top.WAIT=$$w -o $(LOG)/sim_w$$w $(RTL) $(TB); \
	   for t in $(TESTS); do \
	     vvp -n $(LOG)/sim_w$$w +TEST=$$t | grep -q "TEST PASSED" && r=PASS || r=FAIL; \
	     printf "%-28s %s\n" $${t}_w$${w}_s1 $$r; done; \
	   for s in $(SEEDS); do \
	     vvp -n $(LOG)/sim_w$$w +TEST=random +SEED=$$s +N=$(N) | grep -q "TEST PASSED" && r=PASS || r=FAIL; \
	     printf "%-28s %s\n" random_w$${w}_s$$s $$r; done; \
	 done
	@./scripts/fcov_merge.sh

icarus_bughunt:
	@./scripts/bug_hunt.sh icarus

$(LOG) $(COV):
	mkdir -p $@

clean:
	rm -rf work $(LOG) $(COV) transcript modelsim.ini *.wlf vsim_stacktrace.vstf
