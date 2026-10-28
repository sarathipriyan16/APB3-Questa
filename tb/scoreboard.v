// ---------------------------------------------------------------
// scoreboard.v : register model + checker of every transfer
//   Keeps its own copy of the registers, written from the spec.
//   For each completed transfer (from the monitor) it predicts
//     - whether PSLVERR should be 1
//     - for reads: what PRDATA should be
//   and compares with what the DUT did.
// ---------------------------------------------------------------
`timescale 1ns/1ps

module scoreboard;
  reg [31:0] model [0:3];                  // CTRL, DATA, SCRATCH, ID
  integer    checked, mismatches, writes, reads, errs;

  initial begin
    model[0] = 32'h0;  model[1] = 32'h0;  model[2] = 32'h0;
    model[3] = 32'hA9B3_0001;              // ID register value from the spec
    checked = 0;  mismatches = 0;  writes = 0;  reads = 0;  errs = 0;
  end

  task check;
    input        wr;
    input [7:0]  addr;
    input [31:0] wdata, rdata;
    input        slverr;
    reg          exp_err;
    begin
      checked = checked + 1;
      exp_err = (addr >= 8'h10) || (addr[1:0] != 2'b00) || (wr && addr[3:2] == 2'd3);
      if (slverr !== exp_err) begin
        mismatches = mismatches + 1;
        if (mismatches <= 10)
          $display("SCOREBOARD MISMATCH at %0d ns: %s 0x%h: PSLVERR=%b, expected %b",
                   $time, wr ? "write" : "read", addr, slverr, exp_err);
      end
      if (exp_err)
        errs = errs + 1;
      else if (wr) begin
        writes = writes + 1;
        model[addr[3:2]] = wdata;          // update the model
      end else begin
        reads = reads + 1;
        if (rdata !== model[addr[3:2]]) begin
          mismatches = mismatches + 1;
          if (mismatches <= 10)
            $display("SCOREBOARD MISMATCH at %0d ns: read 0x%h: PRDATA=0x%h, expected 0x%h",
                     $time, addr, rdata, model[addr[3:2]]);
        end
      end
    end
  endtask

  task report;
    $display("SCOREBOARD: %0d transfers checked (%0d writes, %0d reads, %0d error responses), %0d mismatches",
             checked, writes, reads, errs, mismatches);
  endtask
endmodule
