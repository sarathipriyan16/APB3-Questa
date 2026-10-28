# ARM AMBA APB3 slave: design and verification project (QuestaSim)

A small APB3 slave (completer) with four registers, wait states and error responses,
plus a complete Verilog-2001 verification environment: bus functional model, monitor,
scoreboard with a register model, protocol checker, functional coverage, directed and
random tests, regression, code coverage and a bug hunt.

## 1. File structure

```
apb3_questa/
├── Makefile                 every command (type: make help)
├── README.md
├── rtl/
│   └── apb3_regs.v          the design: APB3 slave, 4 registers, WAIT_STATES parameter
├── tb/
│   ├── tb_top.v             top: clock, reset, DUT, all parts below, includes the tests, final report
│   ├── apb_master.v         BFM: write / read / idle tasks that drive the APB3 bus
│   ├── apb_monitor.v        watches the bus, sends each finished transfer onwards
│   ├── scoreboard.v         register model: predicts PSLVERR and PRDATA, compares
│   ├── apb_checker.v        protocol assertions R0..R8 (bus) and W1 (inside the slave)
│   └── apb_coverage.v       26 functional coverage bins
├── tests/                   one directory per test (see tests/README.md)
│   ├── reset_values/        test_reset_values.v + README.md
│   ├── write_read/
│   ├── ro_write/
│   ├── bad_addr/
│   ├── unaligned/
│   ├── back2back/
│   └── random/
└── scripts/
    ├── files.f              compile list
    ├── wave.do              waveform layout for make gui
    ├── sim.do               whole flow from the QuestaSim GUI (no make)
    ├── fcov_merge.sh        adds up functional coverage of all runs
    └── bug_hunt.sh          inserts known bugs, reports what caught them
```
Generated: `work/` (compiled library), `logs/` (one .log per run, functional coverage files),
`coverage/` (one .ucdb per run, merged.ucdb, code_coverage.txt, html/).

## 2. The design

| Address | Register | Access | Reset |
|---|---|---|---|
| 0x00 | CTRL | read / write | 0x0000_0000 |
| 0x04 | DATA | read / write | 0x0000_0000 |
| 0x08 | SCRATCH | read / write | 0x0000_0000 |
| 0x0C | ID | read only | 0xA9B3_0001 |

PSLVERR = 1 for: address 0x10 or above, an address that is not a multiple of 4, or a write to ID.
A transfer with an error changes nothing. `WAIT_STATES` (0..7) is the number of cycles PREADY
stays low in every ACCESS phase. The testbench sets it with `WAIT`.

## 3. Setup (once)

```bash
export PATH=/path/to/questasim/bin:$PATH
export SALT_LICENSE_SERVER=port@licence-server     # or LM_LICENSE_FILE on older versions
vsim -version                                      # check
```

## 4. Commands

| Command | What it does |
|---|---|
| `make sim TEST=write_read WAIT=2` | compile and run one test in batch mode |
| `make sim TEST=random SEED=5 N=500` | random test: 500 transfers, seed 5 |
| `make trace TEST=back2back` | print every APB transfer as it completes |
| `make gui TEST=write_read WAIT=2` | QuestaSim GUI, waveform already set up |
| `make regress` | 6 directed tests + 5 random seeds, each with WAIT = 0, 1, 2, 3 (44 runs), PASS/FAIL table, merged functional and code coverage |
| `make fcov` | merged functional coverage of the runs in logs/ |
| `make cov_report` | merged code coverage: summary, text and HTML |
| `make bughunt` | 11 known bugs, which part of the testbench catches each |
| `make icarus ...`, `make icarus_regress` | same with the free Icarus Verilog |
| `make clean` | delete everything generated |

Tests: `reset_values`, `write_read`, `ro_write`, `bad_addr`, `unaligned`, `back2back`, `random`, `all`.
Each test lives in its own directory under `tests/`; the files are included by `tb/tb_top.v`,
so every compile command adds the project root to the include path (`+incdir+.` / `-I.`).

Windows lab PCs: QuestaSim Transcript -> `cd C:/path/to/apb3_questa` -> `do scripts/sim.do`.

## 5. How a test decides PASS or FAIL

Every run ends with `TEST PASSED` only if:
* the **scoreboard** found no mismatch (PSLVERR and read data match the register model),
* the **checker** found no protocol violation,
* the test name was known and at least one transfer happened.

A watchdog (`+TIMEOUT=ns`, default 200 us) ends the run with FAIL if the slave never answers.

## 6. Coverage

* **Functional** (`tb/apb_coverage.v`): 26 bins: register x direction, OKAY and the three error
  kinds, 0 / 1 / 2 / 3+ wait states, back-to-back / 1 idle / 2+ idle, write data all-0 / all-1 /
  other, and sequences (read before any write, read after write, error then OK, write after write).
  The wait-state bins can only be filled by running with different `WAIT` values: that is why
  the regression loops over WAIT.
* **Code** (QuestaSim): the RTL is compiled with `+cover=bcestf`
  (branch, condition, expression, statement, toggle, FSM); each run saves a `.ucdb`;
  `make cov_report` merges them.

## 7. Bug hunt (results with Icarus Verilog)

| Bug | Caught by |
|---|---|
| write in SETUP phase (no PENABLE check) | checker W1 |
| PSLVERR for the whole ACCESS phase | checker R6 (only with wait states) |
| read-only ID register is writable | scoreboard |
| unaligned address not detected | scoreboard |
| unmapped address aliases a register | scoreboard |
| DATA and SCRATCH swapped on read | scoreboard |
| wrong reset value of DATA | scoreboard (reset_values test) |
| write happens even on error | scoreboard |
| PREADY never comes | checker R8 + watchdog |
| byte 3 of CTRL not written | scoreboard |
| write ignores PREADY (early write) | checker W1 (only with wait states) |
