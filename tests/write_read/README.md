# Test: write_read

**Requirements:** APB-02

Writes data patterns into every read/write register and reads each one back.

## What it does

* patterns 0x0000_0000, 0xFFFF_FFFF, 0xA5A5_A5A5, 0x5A5A_5A5A
* each pattern XOR the register index, so every register gets a different value
* for CTRL, DATA, SCRATCH: write, 1 idle cycle, read back

24 transfers (4 patterns x 3 registers x write+read).

## How it passes

The test only makes BFM calls (`wr`, `rdr`, `bfm.idle`). The monitor sees every
finished transfer and the scoreboard compares PSLVERR and PRDATA with its register
model; the checker watches the protocol. The run ends with `TEST PASSED` only if
both report no failures.

## Run it

```bash
make sim TEST=write_read WAIT=2
make gui TEST=write_read WAIT=2        # with the waveform
```

The code is in `test_write_read.v`, a single task `test_write_read` included by `tb/tb_top.v`.
