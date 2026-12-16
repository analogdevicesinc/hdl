// ***************************************************************************
// ***************************************************************************
// Copyright (C) 2026 Analog Devices, Inc. All rights reserved.
//
// In this HDL repository, there are many different and unique modules, consisting
// of various HDL (Verilog or VHDL) components. The individual modules are
// developed independently, and may be accompanied by separate and unique license
// terms.
//
// The user should read each of these license terms, and understand the
// freedoms and responsibilities that he or she has by using this source/core.
//
// This core is distributed in the hope that it will be useful, but WITHOUT ANY
// WARRANTY; without even the implied warranty of MERCHANTABILITY or FITNESS FOR
// A PARTICULAR PURPOSE.
//
// Redistribution and use of source or resulting binaries, with or without modification
// of this file, are permitted under one of the following two license terms:
//
//   1. The GNU General Public License version 2 as published by the
//      Free Software Foundation, which can be found in the top level directory
//      of this repository (LICENSE_GPL2), and also online at:
//      <https://www.gnu.org/licenses/old-licenses/gpl-2.0.html>
//
// OR
//
//   2. An ADI specific BSD license, which can be found in the top level directory
//      of this repository (LICENSE_ADIBSD), and also on-line at:
//      https://github.com/analogdevicesinc/hdl/blob/main/LICENSE_ADIBSD
//      This will allow to generate bit files and not release the source code,
//      as long as it attaches to an ADI device.
//
// ***************************************************************************
// ***************************************************************************

`timescale 1ns/100ps

// Sticky flag for the ADAQ4380 ALERT_N pin (shared with SDOD).
// The pin is low from end of conversion until the next CS fall (~780 ns at
// 1 MSPS), so software polling can miss it. A falling edge of the pin sets
// ALERT_FLAG (if ALERT_EN); software clears it by writing 1 (W1C).
// An alert seen in frame k belongs to the data read in frame k+1.
// No glitch filter: any low pulse sampled by the 2-flop synchronizer counts.
// Register decode is pipelined one cycle (timing); up_axi waits on wack/rack.
// irq is registered (glitch-free into IRQ_F2P): follows alert_flag & mask one
// cycle later. ASYNC_REG on the synchronizer: axi_ad738x_alert_constr.xdc.

module axi_ad738x_alert #(
  parameter ID      = 0,
  parameter VERSION = 32'h00010000
) (
  input           alert_n,   // asynchronous, active low
  output  reg     irq,

  // axi interface

  input           s_axi_aclk,
  input           s_axi_aresetn,
  input           s_axi_awvalid,
  input   [15:0]  s_axi_awaddr,
  output          s_axi_awready,
  input           s_axi_wvalid,
  input   [31:0]  s_axi_wdata,
  input   [3:0]   s_axi_wstrb,
  output          s_axi_wready,
  output          s_axi_bvalid,
  output  [1:0]   s_axi_bresp,
  input           s_axi_bready,
  input           s_axi_arvalid,
  input   [15:0]  s_axi_araddr,
  output          s_axi_arready,
  output          s_axi_rvalid,
  output  [1:0]   s_axi_rresp,
  output  [31:0]  s_axi_rdata,
  input           s_axi_rready,
  input   [ 2:0]  s_axi_awprot,
  input   [ 2:0]  s_axi_arprot
);

  // register word addresses (byte offset / 4), full 14-bit decode (no aliases)
  localparam [13:0] REG_VERSION  = 14'h0000;
  localparam [13:0] REG_ID       = 14'h0001;
  localparam [13:0] REG_SCRATCH  = 14'h0002;
  localparam [13:0] REG_CONTROL  = 14'h0004;
  localparam [13:0] REG_IRQ_MASK = 14'h0005;
  localparam [13:0] REG_STATUS   = 14'h0006;
  localparam [13:0] REG_LIVE     = 14'h0007;

  // one-hot read select indices
  localparam RSEL_VERSION  = 0;
  localparam RSEL_ID       = 1;
  localparam RSEL_SCRATCH  = 2;
  localparam RSEL_CONTROL  = 3;
  localparam RSEL_IRQ_MASK = 4;
  localparam RSEL_STATUS   = 5;
  localparam RSEL_LIVE     = 6;
  localparam RSEL_WIDTH    = 7;

  // decode stage (registered)
  reg                     wreq_d;
  reg     [31:0]          wdata_d;
  reg                     wsel_scratch_d;
  reg                     wsel_control_d;
  reg                     wsel_irq_mask_d;
  reg                     wsel_status_d;
  reg                     rreq_d;
  reg     [RSEL_WIDTH-1:0] rsel_d;

  reg     [31:0]  up_rdata;
  reg             up_wack;
  reg             up_rack;
  reg     [31:0]  scratch;
  reg             alert_en;
  reg             irq_mask;
  reg             alert_flag;
  reg             alert_d1;

  wire            up_rreq_s;
  wire            up_wreq_s;
  wire    [13:0]  up_raddr_s;
  wire    [13:0]  up_waddr_s;
  wire    [31:0]  up_wdata_s;
  wire            alert_sync_n_s;
  wire            alert_s;
  wire            alert_fall_s;
  wire            status_clr_s;

  // sync the raw pin (no logic before the first flop), invert afterwards
  sync_bits #(
    .NUM_OF_BITS (1),
    .ASYNC_CLK (1)
  ) i_sync_alert (
    .in_bits (alert_n),
    .out_resetn (s_axi_aresetn),
    .out_clk (s_axi_aclk),
    .out_bits (alert_sync_n_s));

  // sync_bits resets to 0 (= alert after inversion); alert_d1 resets to 1 so
  // reset release never looks like a falling edge of the pin. LIVE may read 1
  // for the 2 sync cycles after reset.
  assign alert_s      = ~alert_sync_n_s;
  assign alert_fall_s = alert_s & ~alert_d1;
  assign status_clr_s = wreq_d & wsel_status_d & wdata_d[0];

  // address decode stage

  always @(posedge s_axi_aclk) begin
    if (s_axi_aresetn == 1'b0) begin
      wreq_d          <= 1'b0;
      wdata_d         <= 32'd0;
      wsel_scratch_d  <= 1'b0;
      wsel_control_d  <= 1'b0;
      wsel_irq_mask_d <= 1'b0;
      wsel_status_d   <= 1'b0;
      rreq_d          <= 1'b0;
      rsel_d          <= {RSEL_WIDTH{1'b0}};
    end else begin
      wreq_d          <= up_wreq_s;
      wdata_d         <= up_wdata_s;
      wsel_scratch_d  <= (up_waddr_s == REG_SCRATCH);
      wsel_control_d  <= (up_waddr_s == REG_CONTROL);
      wsel_irq_mask_d <= (up_waddr_s == REG_IRQ_MASK);
      wsel_status_d   <= (up_waddr_s == REG_STATUS);
      rreq_d          <= up_rreq_s;
      rsel_d[RSEL_VERSION]  <= (up_raddr_s == REG_VERSION);
      rsel_d[RSEL_ID]       <= (up_raddr_s == REG_ID);
      rsel_d[RSEL_SCRATCH]  <= (up_raddr_s == REG_SCRATCH);
      rsel_d[RSEL_CONTROL]  <= (up_raddr_s == REG_CONTROL);
      rsel_d[RSEL_IRQ_MASK] <= (up_raddr_s == REG_IRQ_MASK);
      rsel_d[RSEL_STATUS]   <= (up_raddr_s == REG_STATUS);
      rsel_d[RSEL_LIVE]     <= (up_raddr_s == REG_LIVE);
    end
  end

  // alert capture

  always @(posedge s_axi_aclk) begin
    if (s_axi_aresetn == 1'b0) begin
      alert_d1   <= 1'b1;
      alert_flag <= 1'b0;
      irq        <= 1'b0;
    end else begin
      alert_d1   <= alert_s;
      irq        <= alert_flag & irq_mask;
      // set wins over a same-cycle clear so a re-assert is never lost
      if (alert_fall_s == 1'b1 && alert_en == 1'b1) begin
        alert_flag <= 1'b1;
      end else if (status_clr_s == 1'b1) begin
        alert_flag <= 1'b0;
      end
    end
  end

  // register write

  always @(posedge s_axi_aclk) begin
    if (s_axi_aresetn == 1'b0) begin
      up_wack  <= 1'b0;
      scratch  <= 32'd0;
      alert_en <= 1'b0;
      irq_mask <= 1'b0;
    end else begin
      up_wack <= wreq_d;
      if (wreq_d == 1'b1) begin
        if (wsel_scratch_d == 1'b1) begin
          scratch <= wdata_d;
        end
        if (wsel_control_d == 1'b1) begin
          alert_en <= wdata_d[0];
        end
        if (wsel_irq_mask_d == 1'b1) begin
          irq_mask <= wdata_d[0];
        end
      end
    end
  end

  // register read

  always @(posedge s_axi_aclk) begin
    if (s_axi_aresetn == 1'b0) begin
      up_rack  <= 1'b0;
      up_rdata <= 32'd0;
    end else begin
      up_rack <= rreq_d;
      if (rreq_d == 1'b1) begin
        case (1'b1)
          rsel_d[RSEL_VERSION]:  up_rdata <= VERSION;
          rsel_d[RSEL_ID]:       up_rdata <= ID;
          rsel_d[RSEL_SCRATCH]:  up_rdata <= scratch;
          rsel_d[RSEL_CONTROL]:  up_rdata <= {31'h0, alert_en};
          rsel_d[RSEL_IRQ_MASK]: up_rdata <= {31'h0, irq_mask};
          rsel_d[RSEL_STATUS]:   up_rdata <= {31'h0, alert_flag};
          rsel_d[RSEL_LIVE]:     up_rdata <= {31'h0, alert_s};
          default:               up_rdata <= 32'd0;
        endcase
      end else begin
        up_rdata <= 32'd0;
      end
    end
  end

  // up bus interface

  up_axi i_up_axi (
    .up_rstn(s_axi_aresetn),
    .up_clk(s_axi_aclk),
    .up_axi_awvalid(s_axi_awvalid),
    .up_axi_awaddr(s_axi_awaddr),
    .up_axi_awready(s_axi_awready),
    .up_axi_wvalid(s_axi_wvalid),
    .up_axi_wdata(s_axi_wdata),
    .up_axi_wstrb(s_axi_wstrb),
    .up_axi_wready(s_axi_wready),
    .up_axi_bvalid(s_axi_bvalid),
    .up_axi_bresp(s_axi_bresp),
    .up_axi_bready(s_axi_bready),
    .up_axi_arvalid(s_axi_arvalid),
    .up_axi_araddr(s_axi_araddr),
    .up_axi_arready(s_axi_arready),
    .up_axi_rvalid(s_axi_rvalid),
    .up_axi_rresp(s_axi_rresp),
    .up_axi_rdata(s_axi_rdata),
    .up_axi_rready(s_axi_rready),
    .up_wreq (up_wreq_s),
    .up_waddr (up_waddr_s),
    .up_wdata (up_wdata_s),
    .up_wack (up_wack),
    .up_rreq (up_rreq_s),
    .up_raddr (up_raddr_s),
    .up_rdata (up_rdata),
    .up_rack (up_rack));

endmodule
