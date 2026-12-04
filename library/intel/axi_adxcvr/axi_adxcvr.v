// ***************************************************************************
// ***************************************************************************
// Copyright (C) 2014-2024, 2026 Analog Devices, Inc. All rights reserved.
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

`timescale 1ns/1ps

module axi_adxcvr #(

  // parameters

  parameter   integer ID = 0,
  parameter   [ 7:0]  FPGA_TECHNOLOGY = 0,
  parameter   [ 7:0]  FPGA_FAMILY = 0,
  parameter   [ 7:0]  SPEED_GRADE = 0,
  parameter   [ 7:0]  DEV_PACKAGE = 0,
  parameter   [15:0]  FPGA_VOLTAGE = 0,
  parameter   integer XCVR_TYPE = 0,
  parameter   integer TX_OR_RX_N = 0,
  parameter   integer NUM_OF_LANES = 4,
  parameter   integer NUM_OF_PHYS = 1,
  parameter   integer RESET_FSM_EN = 0,
  parameter   integer EXT_CTRL = 0,
  parameter           GTS = (FPGA_TECHNOLOGY == 105 || FPGA_TECHNOLOGY == 106),
  parameter           LOCKED_W = GTS ? NUM_OF_LANES : 1,
  // On GTS the ready/reset_ack handshake is per PHY instance, not per lane.
  parameter           READY_W = GTS ? NUM_OF_PHYS : NUM_OF_LANES,
  parameter           RESET_W = GTS ? NUM_OF_PHYS : 1
) (

  // xcvr, lane-pll and ref-pll are shared

  output                        up_rst,
  input    [LOCKED_W-1 : 0]     up_pll_locked,
  input    [NUM_OF_LANES-1:0]   up_rx_lockedtodata,
  // Lock of a PLL that generates the link clock outside the transceiver, like
  // the gearbox link clock of an external PHY. Tied high when there is none.
  input                         up_link_pll_locked,
  input    [READY_W-1  : 0]     up_ready,
  input    [READY_W-1  : 0]     up_reset_ack,

  output   [RESET_W-1  : 0]     xcvr_reset,

  // Per-PHY observability. The register map only ever reports these reduced
  // across every PHY, which cannot say which PHY is holding the link down.
  output   [RESET_W-1  : 0]     phy_reset_done,
  output   [READY_W-1  : 0]     phy_ready,
  output   [READY_W-1  : 0]     phy_reset_ack,

  // EXT_CTRL only. ext_resetn is asynchronous, ext_status is on s_axi_aclk.
  input                         ext_resetn,
  output                        ext_status,

  input                         s_axi_aclk,
  input                         s_axi_aresetn,
  input                         s_axi_awvalid,
  input   [11:0]                s_axi_awaddr,
  input   [ 2:0]                s_axi_awprot,
  output                        s_axi_awready,
  input                         s_axi_wvalid,
  input   [31:0]                s_axi_wdata,
  input   [ 3:0]                s_axi_wstrb,
  output                        s_axi_wready,
  output                        s_axi_bvalid,
  output  [ 1:0]                s_axi_bresp,
  input                         s_axi_bready,
  input                         s_axi_arvalid,
  input   [11:0]                s_axi_araddr,
  input   [ 2:0]                s_axi_arprot,
  output                        s_axi_arready,
  output                        s_axi_rvalid,
  output  [ 1:0]                s_axi_rresp,
  output  [31:0]                s_axi_rdata,
  input                         s_axi_rready
);

  // The register map reports one ready/reset_ack bit, so a multi-PHY link is
  // only ready once every PHY is.
  localparam UP_READY_W = GTS ? 1 : NUM_OF_LANES;

  // internal signals

  wire                          up_rstn;
  wire                          up_clk;
  wire                          up_wreq;
  wire    [ 9:0]                up_waddr;
  wire    [31:0]                up_wdata;
  wire                          up_wack;
  wire                          up_rreq;
  wire    [ 9:0]                up_raddr;
  wire    [31:0]                up_rdata;
  wire                          up_rack;

  // clk & rst

  assign up_rstn = s_axi_aresetn;
  assign up_clk = s_axi_aclk;

  wire [READY_W-1:0]    up_ready_s;
  wire [READY_W-1:0]    up_reset_ack_s;
  wire [LOCKED_W-1:0]     up_pll_locked_s;
  wire [NUM_OF_LANES-1:0] up_rx_lockedtodata_s;
  wire                    up_link_pll_locked_s;
  wire [RESET_W-1:0]    fsm_ack_latched;
  wire [UP_READY_W-1:0] up_ready_int;
  wire                  up_reset_ack_int;

  genvar i;
  generate
  if (GTS && RESET_FSM_EN) begin: g_reset_fsm

    for (i = 0; i < NUM_OF_PHYS; i = i + 1) begin: g_phy
      adxcvr_gts_phy_reset i_phy_reset (
        .clk (up_clk),
        .resetn (up_rstn),
        .req (up_rst),
        .reset_ack (up_reset_ack_s[i]),
        .ready (up_ready_s[i]),
        .reset (xcvr_reset[i]),
        .ack_latched (fsm_ack_latched[i]),
        .done (phy_reset_done[i]));
    end

    assign up_reset_ack_int = &fsm_ack_latched;

  end else begin: g_reset_direct

    assign xcvr_reset = {RESET_W{up_rst}};
    assign fsm_ack_latched = {RESET_W{1'b0}};
    assign phy_reset_done = {RESET_W{1'b0}};
    assign up_reset_ack_int = &up_reset_ack_s;

  end

  assign phy_ready = up_ready_s;
  assign phy_reset_ack = up_reset_ack_s;

  if (GTS) begin
    assign up_ready_int = &up_ready_s;
  end else begin
    assign up_ready_int = up_ready_s;
  end
  endgenerate

  // The per-lane lock bits are synchronized individually and only then reduced,
  // so no combinational logic sits in front of the synchronizers.
  sync_bits #(
    .NUM_OF_BITS(LOCKED_W),
    .ASYNC_CLK(1)
  ) i_pll_locked_cdc (
    .in_bits(up_pll_locked),
    .out_clk(up_clk),
    .out_resetn(up_rstn),
    .out_bits(up_pll_locked_s));

  sync_bits #(
    .NUM_OF_BITS(NUM_OF_LANES),
    .ASYNC_CLK(1)
  ) i_rx_lockedtodata_cdc (
    .in_bits(up_rx_lockedtodata),
    .out_clk(up_clk),
    .out_resetn(up_rstn),
    .out_bits(up_rx_lockedtodata_s));

  sync_bits #(
    .NUM_OF_BITS(1),
    .ASYNC_CLK(1)
  ) i_link_pll_locked_cdc (
    .in_bits(up_link_pll_locked),
    .out_clk(up_clk),
    .out_resetn(up_rstn),
    .out_bits(up_link_pll_locked_s));

  sync_bits #(
    .NUM_OF_BITS(READY_W),
    .ASYNC_CLK(1)
  ) i_ready_cdc (
    .in_bits(up_ready),
    .out_clk(up_clk),
    .out_resetn(up_rstn),
    .out_bits(up_ready_s));

  sync_bits #(
    .NUM_OF_BITS(READY_W),
    .ASYNC_CLK(1)
  ) i_reset_ack_cdc (
    .in_bits(up_reset_ack),
    .out_clk(up_clk),
    .out_resetn(up_rstn),
    .out_bits(up_reset_ack_s));

  wire                    up_ext_resetn_s;

  sync_bits #(
    .NUM_OF_BITS(1),
    .ASYNC_CLK(1)
  ) i_ext_resetn_cdc (
    .in_bits(ext_resetn),
    .out_clk(up_clk),
    .out_resetn(up_rstn),
    .out_bits(up_ext_resetn_s));

  // instantiations

  axi_adxcvr_up #(
    .ID (ID),
    .XCVR_TYPE (XCVR_TYPE),
    .FPGA_TECHNOLOGY (FPGA_TECHNOLOGY),
    .FPGA_FAMILY (FPGA_FAMILY),
    .SPEED_GRADE (SPEED_GRADE),
    .DEV_PACKAGE (DEV_PACKAGE),
    .FPGA_VOLTAGE (FPGA_VOLTAGE),
    .TX_OR_RX_N (TX_OR_RX_N),
    .NUM_OF_LANES (NUM_OF_LANES),
    .EXT_CTRL (EXT_CTRL),
    .READY_W (UP_READY_W)
  ) i_up (
    .up_ext_resetn (up_ext_resetn_s),
    .up_status (ext_status),
    .up_rst (up_rst),
    .up_pll_locked (&up_pll_locked_s),
    .up_rx_lockedtodata (&up_rx_lockedtodata_s),
    .up_link_pll_locked (up_link_pll_locked_s),
    .up_ready (up_ready_int),
    .up_reset_ack (up_reset_ack_int),
    .up_rstn (up_rstn),
    .up_clk (up_clk),
    .up_wreq (up_wreq),
    .up_waddr (up_waddr),
    .up_wdata (up_wdata),
    .up_wack (up_wack),
    .up_rreq (up_rreq),
    .up_raddr (up_raddr),
    .up_rdata (up_rdata),
    .up_rack (up_rack));

  up_axi #(
    .AXI_ADDRESS_WIDTH (12)
  ) i_axi (
    .up_rstn (up_rstn),
    .up_clk (up_clk),
    .up_axi_awvalid (s_axi_awvalid),
    .up_axi_awaddr (s_axi_awaddr),
    .up_axi_awready (s_axi_awready),
    .up_axi_wvalid (s_axi_wvalid),
    .up_axi_wdata (s_axi_wdata),
    .up_axi_wstrb (s_axi_wstrb),
    .up_axi_wready (s_axi_wready),
    .up_axi_bvalid (s_axi_bvalid),
    .up_axi_bresp (s_axi_bresp),
    .up_axi_bready (s_axi_bready),
    .up_axi_arvalid (s_axi_arvalid),
    .up_axi_araddr (s_axi_araddr),
    .up_axi_arready (s_axi_arready),
    .up_axi_rvalid (s_axi_rvalid),
    .up_axi_rresp (s_axi_rresp),
    .up_axi_rdata (s_axi_rdata),
    .up_axi_rready (s_axi_rready),
    .up_wreq (up_wreq),
    .up_waddr (up_waddr),
    .up_wdata (up_wdata),
    .up_wack (up_wack),
    .up_rreq (up_rreq),
    .up_raddr (up_raddr),
    .up_rdata (up_rdata),
    .up_rack (up_rack));

endmodule
