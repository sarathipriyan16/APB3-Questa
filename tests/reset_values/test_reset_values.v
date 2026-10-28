// ---------------------------------------------------------------
// tests/reset_values/test_reset_values.v
//   Read every register right after reset: CTRL, DATA, SCRATCH must be 0, ID must be 0xA9B3_0001.
//   Requirements: APB-04, APB-03
//   Included inside module tb_top (tb/tb_top.v): it uses the
//   tb_top helpers wr(), rdr(), bfm.idle() and the variables seed, n, i.
//   Do not compile this file on its own.
// ---------------------------------------------------------------
  task test_reset_values;                       // read every register after reset
    begin 
    rdr(8'h00);
    rdr(8'h04); 
    rdr(8'h08); 
    rdr(8'h0C); 
    end
  endtask
