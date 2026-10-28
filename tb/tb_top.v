// ---------------------------------------------------------------
// tb_top.v : verification environment for the APB3 slave
//
//   tests (+TEST=) ---> apb_master (BFM) ===APB3 bus===> DUT apb3_regs
//                                          |
//                          +---------------+---------------+
//                          v               v               v
//                     apb_monitor     apb_checker     (waveform)
//                       |      |
//                       v      v
//                 scoreboard  apb_coverage
//
// Plusargs: +TEST=<name>  +SEED=<n>  +N=<transfers for random>  +TRACE  +TIMEOUT=<ns>
// Parameter: WAIT (wait states of the DUT), set with  vsim -gWAIT=2
// Ends with exactly one line: "TEST PASSED" or "TEST FAILED"
// ---------------------------------------------------------------
`timescale 1ns/1ps

module tb_top;
  parameter WAIT = 0;

  // ---------------- clock and reset ----------------------------------
  reg pclk = 1'b0, presetn = 1'b0;
  always #5 pclk = ~pclk;                       // 100 MHz

  // ---------------- APB bus ----------------------------------------------
  wire        psel, penable, pwrite, pready, pslverr;
  wire [7:0]  paddr;
  wire [31:0] pwdata, prdata;

  apb3_regs #(.WAIT_STATES(WAIT)) dut (
    .pclk(pclk), .presetn(presetn), .psel(psel), .penable(penable), .pwrite(pwrite),
    .paddr(paddr), .pwdata(pwdata), .prdata(prdata), .pready(pready), .pslverr(pslverr));

  apb_master  bfm (.pclk(pclk), .presetn(presetn), .psel(psel), .penable(penable),
                   .pwrite(pwrite), .paddr(paddr), .pwdata(pwdata),
                   .prdata(prdata), .pready(pready), .pslverr(pslverr));
  apb_monitor mon (.pclk(pclk), .presetn(presetn), .psel(psel), .penable(penable),
                   .pwrite(pwrite), .paddr(paddr), .pwdata(pwdata),
                   .prdata(prdata), .pready(pready), .pslverr(pslverr));
  apb_checker chk (.pclk(pclk), .presetn(presetn), .psel(psel), .penable(penable),
                   .pwrite(pwrite), .paddr(paddr), .pwdata(pwdata),
                   .prdata(prdata), .pready(pready), .pslverr(pslverr));
  scoreboard   sb  ();
  apb_coverage cov ();

  // ---------------- test control -------------------------------------
  reg [8*24-1:0] test;
  reg [8*80-1:0] covfile;
  reg [31:0]     rd;
  reg            err;
  integer        seed, n, i, trace, unknown;

  // short names used by the tests
  task wr;  input [7:0] a; input [31:0] d;  bfm.write(a, d, err);  endtask
  task rdr; input [7:0] a;                  bfm.read(a, rd, err);  endtask

  // ---------------- tests: one directory per test, see tests/README.md ------
  //   each file holds one task test_<name>, included here so it can use
  //   wr(), rdr(), bfm.idle(), seed, n and i
  `include "tests/reset_values/test_reset_values.v"
  `include "tests/write_read/test_write_read.v"
  `include "tests/ro_write/test_ro_write.v"
 `include "tests/bad_addr/test_bad_addr.v"
 `include "tests/unaligned/test_unaligned.v"
 `include "tests/back2back/test_back2back.v"
  `include "tests/random/test_random.v"

  // ---------------- main --------------------------------------------------
  initial begin
    if (!$value$plusargs("TEST=%s", test)) test = "all";
    if (!$value$plusargs("SEED=%d", seed)) seed = 1;
    if (!$value$plusargs("N=%d", n))       n = 200;
    trace = $test$plusargs("TRACE");
    unknown = 0;

    $display("==================================================");
    $display(" APB3 test: %0s   WAIT=%0d   SEED=%0d", test, WAIT, seed);
    $display("==================================================");

    repeat (3) @(posedge pclk);
    presetn <= 1'b1;                            // release reset
    @(posedge pclk);

    if      (test == "reset_values") test_reset_values;
    else if (test == "write_read")   test_write_read;
    else if (test == "ro_write")     test_ro_write;
    else if (test == "bad_addr")     test_bad_addr;
    else if (test == "unaligned")    test_unaligned;
    else if (test == "back2back")    test_back2back;
    else if (test == "random")       test_random;
    else if (test == "all") begin
      test_reset_values; test_write_read; test_ro_write; test_bad_addr;
      test_unaligned; test_back2back; test_random;
    end else begin
      $display("ERROR: unknown test %0s", test);  unknown = 1;
    end
    bfm.idle(3);

    // ---------------- report ------------------------------------------------
    sb.report;
    $display("CHECKER: %0d protocol assertion failures", chk.fails);
    $sformat(covfile, "logs/fcov_%0s_w%0d_s%0d.txt", test, WAIT, seed);
    cov.report(covfile);
    $display("--------------------------------------------------");
    if (sb.mismatches == 0 && chk.fails == 0 && unknown == 0 && sb.checked > 0)
      $display("TEST PASSED");
    else
      $display("TEST FAILED");
    $display("--------------------------------------------------");
    $finish;
  end

  // ---------------- watchdog: a hung slave must not hang the simulation ---
  integer timeout_ns;
  initial begin
    if (!$value$plusargs("TIMEOUT=%d", timeout_ns)) timeout_ns = 200000;
    #(timeout_ns);
    $display("ERROR: TIMEOUT after %0d ns (PREADY never came?)", timeout_ns);
    sb.report;
    $display("CHECKER: %0d protocol assertion failures", chk.fails);
    $display("TEST FAILED");
    $finish;
  end

  // optional VCD for Icarus / GTKWave (QuestaSim uses its own .wlf)
  initial if ($test$plusargs("VCD")) begin
    $dumpfile("logs/apb3.vcd");  $dumpvars(0, tb_top);
  end
endmodule
