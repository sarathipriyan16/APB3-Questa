# Tests

One directory per test. Each holds `test_<name>.v` (one task, `test_<name>`) and a README.
`tb/tb_top.v` includes every test file and picks one with `+TEST=<name>`.

| Test | Requirements | Checks |
|---|---|---|
| [reset_values](reset_values/) | APB-04, APB-03 | reset value of every register |
| [write_read](write_read/) | APB-02 | data patterns written and read back |
| [ro_write](ro_write/) | APB-03, APB-06, APB-07 | ID is read-only |
| [bad_addr](bad_addr/) | APB-05, APB-07 | unmapped addresses give PSLVERR |
| [unaligned](unaligned/) | APB-05, APB-07 | unaligned addresses give PSLVERR |
| [back2back](back2back/) | APB-01, APB-02 | transfers with no idle cycles |
| [random](random/) | all | random transfers, repeatable with +SEED |

## Adding a test

1. Create `tests/<name>/test_<name>.v` holding `task test_<name>; ... endtask`
   (use `wr(addr, data)`, `rdr(addr)` and `bfm.idle(n)`).
2. In `tb/tb_top.v`: add `` `include "tests/<name>/test_<name>.v" `` and a line
   `else if (test == "<name>") test_<name>;` (and to the `all` list if wanted).
3. In the `Makefile`: add `<name>` to `TESTS` so `make regress` runs it.
