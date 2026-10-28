// ---------------------------------------------------------------
// apb_master.v : APB3 master (requester) bus functional model (BFM)
//   Turns one task call into one complete APB3 transfer.
//   Rule for the caller: call the tasks right after a rising edge
//   (every task also ends right after a rising edge).
//
//   write(addr, data, err)      one write transfer
//   read (addr, data, err)      one read transfer
//   idle (n)                    n cycles with PSEL = 0
// ---------------------------------------------------------------
`timescale 1ns/1ps

module apb_master (
  input  wire        pclk,
  input  wire        presetn,
  output reg         psel,
  output reg         penable,
  output reg         pwrite,
  output reg  [7:0]  paddr,
  output reg  [31:0] pwdata,
  input  wire [31:0] prdata,
  input  wire        pready,
  input  wire        pslverr
);
  initial begin
    psel = 0; penable = 0; pwrite = 0; paddr = 0; pwdata = 0;
  end

  // one transfer: SETUP, ACCESS, wait for PREADY
  task transfer;
    input         wr;
    input  [7:0]  addr;
    input  [31:0] wdata;
    output [31:0] rdata;
    output        err;
    begin
      psel    <= 1'b1;                 // SETUP phase
      penable <= 1'b0;
      pwrite  <= wr;
      paddr   <= addr;
      pwdata  <= wr ? wdata : 32'h0;
      @(posedge pclk);
      penable <= 1'b1;                 // ACCESS phase
      @(posedge pclk);
      while (!pready) @(posedge pclk); // wait states
      rdata = prdata;                  // values at the completing edge
      err   = pslverr;
      penable <= 1'b0;                 // next: SETUP of a new transfer,
      psel    <= 1'b0;                 //       or IDLE
    end
  endtask

  task write;
    input  [7:0]  addr;
    input  [31:0] data;
    output        err;
    reg    [31:0] dummy;
    transfer(1'b1, addr, data, dummy, err);
  endtask

  task read;
    input  [7:0]  addr;
    output [31:0] data;
    output        err;
    transfer(1'b0, addr, 32'h0, data, err);
  endtask

  task idle;
    input integer n;
    repeat (n) @(posedge pclk);
  endtask
endmodule
