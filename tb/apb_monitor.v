// ---------------------------------------------------------------
// apb_monitor.v : watches the APB bus, never drives it
//   On every rising edge where PSEL, PENABLE and PREADY are all 1,
//   one transfer has completed. The monitor sends it to the
//   scoreboard and to the coverage collector, together with
//   the number of wait states and idle cycles before it.
// ---------------------------------------------------------------
`timescale 1ns/1ps

module apb_monitor (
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
  integer waits, gap, transfers;
  reg     first;
  initial begin waits = 0; gap = 0; transfers = 0; first = 1; end

  always @(posedge pclk) if (presetn) begin
    if (psel && penable && pready) begin           // transfer completes
      transfers = transfers + 1;
      tb_top.sb.check(pwrite, paddr, pwdata, prdata, pslverr);
      tb_top.cov.sample(pwrite, paddr, pwdata, pslverr, waits, first ? 99 : gap);
      if (tb_top.trace)
        $display("%6d ns  %s addr=0x%h data=0x%h %s waits=%0d",
                 $time, pwrite ? "WRITE" : "READ ", paddr,
                 pwrite ? pwdata : prdata, pslverr ? "PSLVERR" : "OKAY   ", waits);
      waits = 0;  gap = 0;  first = 0;
    end else if (psel && penable)
      waits = waits + 1;                            // wait state
    else if (!psel)
      gap = gap + 1;                                // idle cycle
  end
endmodule
