# Test: reset_values

**Requirements:** APB-04, APB-03

Checks the reset value of every register.

## What it does

* read 0x00 (CTRL)  - expect 0x0000_0000
* read 0x04 (DATA)  - expect 0x0000_0000
* read 0x08 (SCRATCH) - expect 0x0000_0000
* read 0x0C (ID)    - expect 0xA9B3_0001

4 transfers, all reads, back to back.

## How it passes

The test only makes BFM calls (`wr`, `rdr`, `bfm.idle`). The monitor sees every
finished transfer and the scoreboard compares PSLVERR and PRDATA with its register
model; the checker watches the protocol. The run ends with `TEST PASSED` only if
both report no failures.

## Run it

```bash
make sim TEST=reset_values WAIT=2
make gui TEST=reset_values WAIT=2        # with the waveform
```

The code is in `test_reset_values.v`, a single task `test_reset_values` included by `tb/tb_top.v`.
