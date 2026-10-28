// ---------------------------------------------------------------
// apb_checker.v : APB3 protocol assertions (plain Verilog)
//   Sampled on every rising edge. "prev" values are from the
//   previous rising edge. Rules R0..R8 come from the APB3 spec and
//   only look at the bus; W1 looks inside the slave (white-box).
// ---------------------------------------------------------------
`timescale 1ns/1ps

module apb_checker #(parameter MAX_WAIT = 16) (
  input wire        pclk,
  input wire        presetn,
  input wire        psel,
  input wire        penable,
  input wire        pwrite,
  input wire [7:0]  paddr,
  input wire [31:0] pwdata,
  input wire [31:0] prdata,
  input wire        pready,
  input wire        pslverr
);
  reg        p_psel, p_penable, p_pwrite, p_pready;
  reg [7:0]  p_paddr;
  reg [31:0] p_pwdata;
  integer    fails, waits;
  initial begin fails = 0; waits = 0; p_psel = 0; p_penable = 0; p_pready = 0; end

  task fail;
    input [8*4-1:0]  id;
    input [8*56-1:0] msg;
    begin
      fails = fails + 1;
      if (fails <= 10) $display("ASSERTION %0s FAILED at %0d ns: %0s", id, $time, msg);
    end
  endtask

  wire setup_prev  = p_psel && !p_penable;
  wire access_prev = p_psel &&  p_penable;

  always @(posedge pclk) begin
    if (!presetn) begin
      // R0: no transfer while in reset
      if (psel !== 1'b0 || penable !== 1'b0) fail("R0", "PSEL / PENABLE active during reset");
    end else begin
      // R1: control signals are never X
      if (^{psel, penable} === 1'bx) fail("R1", "PSEL or PENABLE is X");
      if (psel && ^{pwrite, paddr} === 1'bx) fail("R1", "PADDR or PWRITE is X during a transfer");
      if (psel && pwrite && ^pwdata === 1'bx) fail("R1", "PWDATA is X during a write");
      if (psel && penable && ^{pready, pslverr} === 1'bx) fail("R1", "PREADY or PSLVERR is X in ACCESS");
      // R2: PENABLE only together with PSEL
      if (penable && !psel) fail("R2", "PENABLE high without PSEL");
      // R3: SETUP is always followed by ACCESS
      if (setup_prev && !(psel && penable)) fail("R3", "SETUP not followed by ACCESS");
      // R4: signals stable while the slave inserts wait states
      if (access_prev && !p_pready) begin
        if (!(psel && penable))                fail("R4", "transfer dropped during a wait state");
        if (paddr !== p_paddr || pwrite !== p_pwrite)
                                               fail("R4", "PADDR / PWRITE changed in ACCESS");
        if (pwrite && pwdata !== p_pwdata)     fail("R4", "PWDATA changed in ACCESS");
      end
      // R5: PENABLE goes low after the transfer completes
      if (access_prev && p_pready && penable)  fail("R5", "PENABLE still high after the transfer ended");
      // R6: PSLVERR only in the last cycle of ACCESS
      if (pslverr && !(psel && penable && pready)) fail("R6", "PSLVERR outside the last ACCESS cycle");
      // R7: read data known when a read completes without error
      if (psel && penable && pready && !pwrite && !pslverr && ^prdata === 1'bx)
                                               fail("R7", "PRDATA is X at the end of a read");
      // R8: the slave must answer in time
      if (psel && penable && !pready) waits = waits + 1; else waits = 0;
      if (waits == MAX_WAIT)                   fail("R8", "PREADY low for too long (slave hang)");
    end
    p_psel <= psel;  p_penable <= penable;  p_pwrite <= pwrite;  p_pready <= pready;
    p_paddr <= paddr;  p_pwdata <= pwdata;
  end

  // ------------------------------------------------------------------
  // W1 (white-box): looks INSIDE the slave. A register may only change
  // on the rising edge that completes a write transfer. Bus-level rules
  // cannot see a register written too early with the right data.
  // ------------------------------------------------------------------
  reg [95:0] p_regs;
  reg        p_wr_done;
  initial p_wr_done = 0;
  always @(posedge pclk) begin
    if (presetn && p_regs !== {tb_top.dut.ctrl, tb_top.dut.data, tb_top.dut.scratch} && !p_wr_done)
      fail("W1", "register changed without a completed write");
    p_regs    <= {tb_top.dut.ctrl, tb_top.dut.data, tb_top.dut.scratch};
    p_wr_done <= psel && penable && pready && pwrite;
  end
endmodule
