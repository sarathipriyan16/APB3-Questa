// ---------------------------------------------------------------
// apb_coverage.v : functional coverage for the APB3 slave
//   sample() is called by the monitor for every completed transfer.
//   Each "bin" counts how often one interesting situation happened.
//   A bin with 0 hits is a HOLE: that case was never tested.
// ---------------------------------------------------------------
`timescale 1ns/1ps

module apb_coverage;
  localparam NB = 26;
  integer hits [0:NB-1];
  reg [8*24-1:0] bname [0:NB-1];
  reg [31:0] last_wr_addr;
  reg        any_write;
  integer i;

  initial begin
    for (i = 0; i < NB; i = i + 1) hits[i] = 0;
    any_write = 0;  last_wr_addr = 32'hFFFF_FFFF;
    // register x direction (cross)
    bname[0]  = "write_CTRL";      bname[1]  = "write_DATA";
    bname[2]  = "write_SCRATCH";   bname[3]  = "write_ID";
    bname[4]  = "read_CTRL";       bname[5]  = "read_DATA";
    bname[6]  = "read_SCRATCH";    bname[7]  = "read_ID";
    // responses
    bname[8]  = "resp_OKAY";       bname[9]  = "err_unmapped";
    bname[10] = "err_unaligned";   bname[11] = "err_write_RO";
    // wait states
    bname[12] = "waits_0";         bname[13] = "waits_1";
    bname[14] = "waits_2";         bname[15] = "waits_3_or_more";
    // spacing between transfers
    bname[16] = "back_to_back";    bname[17] = "gap_1_idle";
    bname[18] = "gap_2_or_more";
    // write data values
    bname[19] = "wdata_all_0";     bname[20] = "wdata_all_1";
    bname[21] = "wdata_other";
    // sequences
    bname[22] = "read_before_any_write";
    bname[23] = "read_after_write_same";
    bname[24] = "err_then_ok";     bname[25] = "write_after_write";
  end

  reg last_err, last_was_write;
  initial begin last_err = 0; last_was_write = 0; end

  task hit; input integer b; hits[b] = hits[b] + 1; endtask

  task sample;
    input        wr;
    input [7:0]  addr;
    input [31:0] wdata;
    input        err;
    input integer waits, gap;
    begin
      if (addr < 8'h10 && addr[1:0] == 0) hit((wr ? 0 : 4) + addr[3:2]);
      if (!err)                                    hit(8);
      else if (addr >= 8'h10)                      hit(9);
      else if (addr[1:0] != 0)                     hit(10);
      else                                         hit(11);
      if (waits == 0) hit(12); else if (waits == 1) hit(13); else if (waits == 2) hit(14); else hit(15);
      if (gap == 0) hit(16); else if (gap == 1) hit(17); else if (gap != 99) hit(18);
      if (wr && !err) begin
        if (wdata == 32'h0) hit(19); else if (wdata == 32'hFFFF_FFFF) hit(20); else hit(21);
      end
      if (!wr && !err && !any_write)                       hit(22);
      if (!wr && !err && last_was_write && addr == last_wr_addr) hit(23);
      if (last_err && !err)                                hit(24);
      if (wr && !err && last_was_write)                    hit(25);
      if (wr && !err) begin any_write = 1; last_wr_addr = addr; end
      last_was_write = wr && !err;
      last_err = err;
    end
  endtask

  task report;
    input [8*80-1:0] fname;
    integer fd, covered;
    begin
      covered = 0;
      fd = $fopen(fname, "w");
      $display("FUNCTIONAL COVERAGE");
      for (i = 0; i < NB; i = i + 1) begin
        if (hits[i] > 0) covered = covered + 1;
        $display("  %6d  %0s%0s", hits[i], bname[i], (hits[i] == 0) ? "   <-- HOLE" : "");
        if (fd) $fdisplay(fd, "%0s %0d", bname[i], hits[i]);
      end
      if (fd) $fclose(fd);
      $display("  bins covered: %0d / %0d  (%0d%%)", covered, NB, covered * 100 / NB);
    end
  endtask
endmodule
