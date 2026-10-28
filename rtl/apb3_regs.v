// ---------------------------------------------------------------
// apb3_regs.v : ARM AMBA APB3 slave (completer) with 4 registers
//
//   Address  Name     Access  Reset value
//   0x00     CTRL     RW      0x0000_0000
//   0x04     DATA     RW      0x0000_0000
//   0x08     SCRATCH  RW      0x0000_0000
//   0x0C     ID       RO      0xA9B3_0001
//
//   PSLVERR = 1 for: an address of 0x10 or above, an address that is
//   not a multiple of 4, or a write to the read-only ID register.
//   A transfer with an error does not change any register.
//
//   WAIT_STATES: number of cycles PREADY is held low in each ACCESS
//   phase (0 = zero-wait-state slave).
// ---------------------------------------------------------------
`timescale 1ns/1ps

module apb3_regs #(
  parameter WAIT_STATES = 0               // 0..7
) (
  input  wire        pclk,
  input  wire        presetn,             // active-low reset
  input  wire        psel,
  input  wire        penable,
  input  wire        pwrite,
  input  wire [7:0]  paddr,
  input  wire [31:0] pwdata,
  output reg  [31:0] prdata,
  output wire        pready,
  output wire        pslverr
);
  localparam [31:0] ID_VALUE = 32'hA9B3_0001;

  reg  [31:0] ctrl, data, scratch;
  reg  [2:0]  wait_cnt;

  // ---------------- decode -------------------------------------------
  wire access    = psel & penable;                  // ACCESS phase
  wire mapped    = (paddr < 8'h10);
  wire aligned   = (paddr[1:0] == 2'b00);
  wire ro_write  = pwrite && (paddr[3:2] == 2'd3);  // write to ID
  wire error     = !mapped || !aligned || ro_write;

  // ---------------- wait states: count cycles in ACCESS ---------------
  always @(posedge pclk or negedge presetn)
    if (!presetn)                       wait_cnt <= 3'd0;
    else if (access && !pready)         wait_cnt <= wait_cnt + 3'd1;
    else                                wait_cnt <= 3'd0;

  assign pready  = (wait_cnt == WAIT_STATES);
  assign pslverr = access && pready && error;       // only in the last cycle

  // ---------------- register writes: last ACCESS cycle, no error ------
  wire wr_en = access && pready && pwrite && !error;

  always @(posedge pclk or negedge presetn)
    if (!presetn) begin
      ctrl    <= 32'h0;
      data    <= 32'h0;
      scratch <= 32'h0;
    end else if (wr_en) begin
      case (paddr[3:2])
        2'd0: ctrl    <= pwdata;
        2'd1: data    <= pwdata;
        2'd2: scratch <= pwdata;
        default: ;                                  // ID is read-only
      endcase
    end

  // ---------------- read data ------------------------------------------
  always @(*) begin
    prdata = 32'h0;
    if (psel && !pwrite && !error)
      case (paddr[3:2])
        2'd0: prdata = ctrl;
        2'd1: prdata = data;
        2'd2: prdata = scratch;
        2'd3: prdata = ID_VALUE;
      endcase
  end
endmodule
