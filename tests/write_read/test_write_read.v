// ---------------------------------------------------------------
// tests/write_read/test_write_read.v
//   Write four data patterns (0, all-ones, A5.., 5A..) into CTRL, DATA and SCRATCH and read each one back.
//   Requirements: APB-02
//   Included inside module tb_top (tb/tb_top.v): it uses the
//   tb_top helpers wr(), rdr(), bfm.idle() and the variables seed, n, i.
//   Do not compile this file on its own.
// ---------------------------------------------------------------
  task test_write_read;                         // patterns into every RW register
    reg [31:0] pat [0:3];
    integer r, p;
    begin
      pat[0] = 32'h0000_0000; pat[1] = 32'hFFFF_FFFF;
      pat[2] = 32'hA5A5_A5A5; pat[3] = 32'h5A5A_5A5A;
      for (p = 0; p < 4; p = p + 1)
        for (r = 0; r < 3; r = r + 1) begin
          wr(r * 4, pat[p] ^ r);  bfm.idle(1);  rdr(r * 4);
        end
    end
  endtask
