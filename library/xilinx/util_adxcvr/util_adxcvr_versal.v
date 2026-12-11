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

// GTM 64B/66B runs the GT at lane rate / 64 and the link at lane rate / 66,
// so the link clock comes from gtm_link_clk.

module util_adxcvr_versal #(
  parameter   integer XCVR_TYPE = 11,
  parameter   integer LINK_MODE = 1,
  parameter   integer DATA_PATH_WIDTH = LINK_MODE == 2 ? 8 : 4,
  parameter   integer RX_NUM_OF_LANES = 8,
  parameter   integer TX_NUM_OF_LANES = 8,
  parameter   integer RX_NUM_RATES = 1,
  parameter   integer TX_NUM_RATES = 1,
  parameter   integer PLL_RST_SEL = 0,
  parameter           SIM_DEVICE = "VERSAL_AI_CORE",
  parameter   integer RX_LANE_INVERT = 0,
  parameter   integer TX_LANE_INVERT = 0,

  parameter   integer NUM_OF_WIZARDS = 1,
  parameter   [ 31:0] QUAD_WIZARD = 32'h0,
  parameter   [  7:0] QUAD_HSCLK1 = 8'hff,
  parameter   integer RX_NUM_OF_LINKS = 1,
  parameter   integer TX_NUM_OF_LINKS = 1,
  parameter   [127:0] RX_LANE_LINK = 128'h0,
  parameter   [127:0] TX_LANE_LINK = 128'h0,
  parameter   [ 31:0] RX_CLK_LANES = 32'h1,
  parameter   [ 31:0] TX_CLK_LANES = 32'h1,

  // At least 1, so that the disabled gt_* ports stay legal
  parameter   integer RX_LANES = (RX_NUM_OF_LANES > 0) ? RX_NUM_OF_LANES : 1,
  parameter   integer TX_LANES = (TX_NUM_OF_LANES > 0) ? TX_NUM_OF_LANES : 1,
  parameter   integer NUM_OF_QUADS = (((RX_NUM_OF_LANES > TX_NUM_OF_LANES) ?
    RX_NUM_OF_LANES : TX_LANES) + 3) / 4,
  parameter   integer RX_LINKS = (RX_NUM_OF_LINKS > 0) ? RX_NUM_OF_LINKS : 1,
  parameter   integer TX_LINKS = (TX_NUM_OF_LINKS > 0) ? TX_NUM_OF_LINKS : 1,
  parameter   integer GT_DATA_WIDTH = (XCVR_TYPE == 13) ? 256 : 128
) (
  input                               up_rstn,
  input                               up_clk,

  input   [ 7:0]                      qpll_ref_clk,
  input   [ 7:0]                      up_qpll_rst,
  input   [ 7:0]                      up_cpll_rst,

  input                               gtm_link_clk,

  input   [31:0]                      rx_p,
  input   [31:0]                      rx_n,
  output  [31:0]                      rx_out_clk,
  input   [31:0]                      rx_clk,
  output  [32*DATA_PATH_WIDTH-1:0]    rx_charisk,
  output  [32*DATA_PATH_WIDTH-1:0]    rx_disperr,
  output  [32*DATA_PATH_WIDTH-1:0]    rx_notintable,
  output  [32*DATA_PATH_WIDTH*8-1:0]  rx_data,
  input   [31:0]                      rx_calign,
  output  [32*2-1:0]                  rx_header,
  output  [31:0]                      rx_block_sync,

  output  [31:0]                      tx_p,
  output  [31:0]                      tx_n,
  output  [31:0]                      tx_out_clk,
  input   [31:0]                      tx_clk,
  input   [32*DATA_PATH_WIDTH-1:0]    tx_charisk,
  input   [32*DATA_PATH_WIDTH*8-1:0]  tx_data,
  input   [32*2-1:0]                  tx_header,

  output  [31:0]                      up_rx_pll_locked,
  input   [31:0]                      up_rx_rst,
  output  [31:0]                      up_rx_rst_done,
  input   [31:0]                      up_rx_lpm_dfe_n,
  input   [32*4-1:0]                  up_rx_prbssel,
  input   [31:0]                      up_rx_prbscntreset,
  input   [31:0]                      up_rx_es_reset,
  output  [31:0]                      up_rx_prbserr,
  output  [31:0]                      up_rx_prbslocked,
  output  [32*2-1:0]                  up_rx_bufstatus,
  input   [31:0]                      up_rx_bufstatus_rst,
  input   [32*3-1:0]                  up_rx_rate,
  input   [31:0]                      up_rx_enb,
  output  [32*16-1:0]                 up_rx_rdata,
  output  [31:0]                      up_rx_ready,

  output  [31:0]                      up_tx_pll_locked,
  input   [31:0]                      up_tx_rst,
  output  [31:0]                      up_tx_rst_done,
  input   [32*4-1:0]                  up_tx_prbssel,
  output  [32*2-1:0]                  up_tx_bufstatus,
  input   [32*3-1:0]                  up_tx_rate,
  input   [31:0]                      up_tx_enb,
  output  [32*16-1:0]                 up_tx_rdata,
  output  [31:0]                      up_tx_ready,

  input   [ 7:0]                      up_qm_rx_enb,
  input   [8*16-1:0]                  up_qm_rx_addr,
  input   [ 7:0]                      up_qm_rx_wr,
  input   [8*32-1:0]                  up_qm_rx_wdata,
  output  [8*32-1:0]                  up_qm_rx_rdata,
  output  [ 7:0]                      up_qm_rx_ready,
  output  [ 7:0]                      up_qm_rx_slverr,
  output  [ 7:0]                      up_qm_rx_powergood,
  input   [ 7:0]                      up_qm_tx_enb,
  input   [8*16-1:0]                  up_qm_tx_addr,
  input   [ 7:0]                      up_qm_tx_wr,
  input   [8*32-1:0]                  up_qm_tx_wdata,
  output  [8*32-1:0]                  up_qm_tx_rdata,
  output  [ 7:0]                      up_qm_tx_ready,
  output  [ 7:0]                      up_qm_tx_slverr,
  output  [ 7:0]                      up_qm_tx_powergood,

  input   [RX_LANES*GT_DATA_WIDTH-1:0] gt_rx_data,
  input   [RX_LANES*6-1:0]            gt_rx_header,
  input   [RX_LANES*2-1:0]            gt_rx_headervalid,
  input   [RX_LANES*16-1:0]           gt_rx_ctrl0,
  input   [RX_LANES*16-1:0]           gt_rx_ctrl1,
  input   [RX_LANES*8-1:0]            gt_rx_ctrl2,
  input   [RX_LANES*8-1:0]            gt_rx_ctrl3,
  output  [RX_LANES-1:0]              gt_rx_gearboxslip,
  output  [RX_LANES-1:0]              gt_rx_slide,
  output  [RX_LANES*8-1:0]            gt_rx_rate,
  output  [RX_LANES-1:0]              gt_rx_usrclk,
  output  [RX_LANES-1:0]              gt_rx_rst,
  output  [RX_LANES-1:0]              gt_rx_pll_rst,
  output  [RX_LANES-1:0]              gt_rx_lpmen,
  output  [RX_LANES*4-1:0]            gt_rx_prbssel,
  output  [RX_LANES-1:0]              gt_rx_prbscntreset,
  output  [RX_LANES-1:0]              gt_rx_eyescanreset,
  input   [RX_LANES-1:0]              gt_rx_prbserr,
  input   [RX_LANES-1:0]              gt_rx_prbslocked,
  input   [RX_LANES*3-1:0]            gt_rx_bufstatus,
  output  [RX_LANES-1:0]              gt_rx_polarity,
  input   [RX_LINKS-1:0]              gt_rx_outclk,
  input   [RX_LINKS-1:0]              gt_rx_clr,
  input   [NUM_OF_WIZARDS-1:0]        gt_rx_rst_done,

  output  [TX_LANES*GT_DATA_WIDTH-1:0] gt_tx_data,
  output  [TX_LANES*6-1:0]            gt_tx_header,
  output  [TX_LANES*16-1:0]           gt_tx_ctrl0,
  output  [TX_LANES*16-1:0]           gt_tx_ctrl1,
  output  [TX_LANES*8-1:0]            gt_tx_ctrl2,
  output  [TX_LANES*8-1:0]            gt_tx_rate,
  output  [TX_LANES-1:0]              gt_tx_usrclk,
  output  [TX_LANES-1:0]              gt_tx_rst,
  output  [TX_LANES-1:0]              gt_tx_pll_rst,
  output  [TX_LANES*4-1:0]            gt_tx_prbssel,
  output  [TX_LANES-1:0]              gt_tx_polarity,
  input   [TX_LANES*2-1:0]            gt_tx_bufstatus,
  input   [TX_LINKS-1:0]              gt_tx_outclk,
  input   [TX_LINKS-1:0]              gt_tx_clr,
  input   [NUM_OF_WIZARDS-1:0]        gt_tx_rst_done,

  output  [NUM_OF_QUADS*4-1:0]        gt_rxp,
  output  [NUM_OF_QUADS*4-1:0]        gt_rxn,
  input   [NUM_OF_QUADS*4-1:0]        gt_txp,
  input   [NUM_OF_QUADS*4-1:0]        gt_txn,

  output  [NUM_OF_QUADS-1:0]          gt_refclk,
  output  [NUM_OF_QUADS-1:0]          gt_lcpll_rst,
  input   [NUM_OF_QUADS*2-1:0]        gt_lcpll_lock,
  input   [NUM_OF_WIZARDS-1:0]        gt_powergood,
  output  [NUM_OF_WIZARDS-1:0]        gt_iloreset,

  output  [NUM_OF_QUADS*18-1:0]       gt_axi_awaddr,
  output  [NUM_OF_QUADS-1:0]          gt_axi_awvalid,
  input   [NUM_OF_QUADS-1:0]          gt_axi_awready,
  output  [NUM_OF_QUADS*32-1:0]       gt_axi_wdata,
  output  [NUM_OF_QUADS-1:0]          gt_axi_wvalid,
  input   [NUM_OF_QUADS-1:0]          gt_axi_wready,
  input   [NUM_OF_QUADS*2-1:0]        gt_axi_bresp,
  input   [NUM_OF_QUADS-1:0]          gt_axi_bvalid,
  output  [NUM_OF_QUADS-1:0]          gt_axi_bready,
  output  [NUM_OF_QUADS*18-1:0]       gt_axi_araddr,
  output  [NUM_OF_QUADS-1:0]          gt_axi_arvalid,
  input   [NUM_OF_QUADS-1:0]          gt_axi_arready,
  input   [NUM_OF_QUADS*32-1:0]       gt_axi_rdata,
  input   [NUM_OF_QUADS*2-1:0]        gt_axi_rresp,
  input   [NUM_OF_QUADS-1:0]          gt_axi_rvalid,
  output  [NUM_OF_QUADS-1:0]          gt_axi_rready,

  output                              gt_freerun_clk,
  output                              gt_axi_resetn
);

  localparam  TRANSCEIVER = (XCVR_TYPE == 13) ? "GTM" :
    (XCVR_TYPE == 12) ? "GTYP" : "GTY";
  localparam  GTM_64B66B = (XCVR_TYPE == 13) && (LINK_MODE == 2);
  localparam  GTY = XCVR_TYPE != 13;
  localparam  RX_OWNS_LCPLL = PLL_RST_SEL == 1;
  localparam  [31:0] RX_INVERT = RX_LANE_INVERT;
  localparam  [31:0] TX_INVERT = TX_LANE_INVERT;
  localparam  integer DW = DATA_PATH_WIDTH * 8;

  function [7:0] wizard_quads;
    input integer k;
    integer q;
    begin
      wizard_quads = 8'd0;
      for (q = 0; q < NUM_OF_QUADS; q = q + 1) begin
        if (QUAD_WIZARD[q*4+:4] == k) begin
          wizard_quads[q] = 1'b1;
        end
      end
    end
  endfunction

  function [7:0] link_wizards;
    input [127:0] lane_link;
    input integer lanes;
    input integer g;
    integer n;
    begin
      link_wizards = 8'd0;
      for (n = 0; n < lanes; n = n + 1) begin
        if ((lane_link[n*4+:4] == g) && (QUAD_WIZARD[(n/4)*4+:4] != 4'hf)) begin
          link_wizards[QUAD_WIZARD[(n/4)*4+:4]] = 1'b1;
        end
      end
    end
  endfunction

  function integer clk_lane_link;
    input [31:0] clk_lanes;
    input integer n;
    integer i;
    begin
      clk_lane_link = 0;
      for (i = 0; i < n; i = i + 1) begin
        clk_lane_link = clk_lane_link + clk_lanes[i];
      end
    end
  endfunction

  reg     [ 7:0]          up_rx_pll_rst_d = 8'h00;
  reg     [ 7:0]          up_tx_pll_rst_d = 8'h00;
  wire    [ 7:0]          rx_mst;
  wire    [ 7:0]          tx_mst;
  reg     [ 6:0]          lcpll_cnt [0:7];
  reg     [ 7:0]          lcpll_req = 8'd0;
  wire    [ 7:0]          lcpll_pulse;
  wire    [ 7:0]          lcpll_lock;
  wire    [ 7:0]          powergood;
  wire    [RX_LINKS-1:0]  rx_link_clk;
  wire    [TX_LINKS-1:0]  tx_link_clk;
  wire    [RX_LINKS-1:0]  rx_link_rst_done;
  wire    [TX_LINKS-1:0]  tx_link_rst_done;
  wire    [31:0]          rx_lane_clk;
  wire    [31:0]          tx_lane_clk;
  wire    [31:0]          rx_lane_rst_done;
  wire    [31:0]          tx_lane_rst_done;
  wire    [31:0]          rx_clk_lane_clk;
  wire    [31:0]          tx_clk_lane_clk;

  wire    [31:0]          up_rx_rst_done_s;
  wire    [31:0]          up_tx_rst_done_s;
  wire    [ 7:0]          up_lcpll_lock_s;
  wire    [ 7:0]          up_powergood_s;

  assign rx_out_clk = GTM_64B66B ? {32{gtm_link_clk}} : rx_clk_lane_clk;
  assign tx_out_clk = GTM_64B66B ? {32{gtm_link_clk}} : tx_clk_lane_clk;
  assign gt_rx_usrclk = GTM_64B66B ? rx_lane_clk[RX_LANES-1:0] : rx_clk[RX_LANES-1:0];
  assign gt_tx_usrclk = GTM_64B66B ? tx_lane_clk[TX_LANES-1:0] : tx_clk[TX_LANES-1:0];
  assign gt_rxp = rx_p[NUM_OF_QUADS*4-1:0];
  assign gt_rxn = rx_n[NUM_OF_QUADS*4-1:0];
  assign gt_freerun_clk = up_clk;
  assign gt_axi_resetn = up_rstn;

  // The channel DRP has no target, it answers with 0

  assign up_rx_rdata = 512'd0;
  assign up_tx_rdata = 512'd0;

  sync_bits #(
    .NUM_OF_BITS (32)
  ) i_up_sync_rx_rst_done (
    .in_bits (rx_lane_rst_done),
    .out_resetn (up_rstn),
    .out_clk (up_clk),
    .out_bits (up_rx_rst_done_s));

  sync_bits #(
    .NUM_OF_BITS (32)
  ) i_up_sync_tx_rst_done (
    .in_bits (tx_lane_rst_done),
    .out_resetn (up_rstn),
    .out_clk (up_clk),
    .out_bits (up_tx_rst_done_s));

  sync_bits #(
    .NUM_OF_BITS (8)
  ) i_up_sync_lcpll_lock (
    .in_bits (lcpll_lock),
    .out_resetn (up_rstn),
    .out_clk (up_clk),
    .out_bits (up_lcpll_lock_s));

  sync_bits #(
    .NUM_OF_BITS (8)
  ) i_up_sync_powergood (
    .in_bits (powergood),
    .out_resetn (up_rstn),
    .out_clk (up_clk),
    .out_bits (up_powergood_s));

  // A level on the Wizard's PLL and datapath reset deadlocks: the Wizard holds
  // its PLLs in master reset while axi_adxcvr waits for their lock. So a
  // RESETN release only pulses it, and the pulse waits for the GT power good.
  assign rx_mst = ~up_cpll_rst & up_rx_pll_rst_d;
  assign tx_mst = ~up_qpll_rst & up_tx_pll_rst_d;

  always @(negedge up_rstn or posedge up_clk) begin
    if (up_rstn == 1'b0) begin
      up_rx_pll_rst_d <= 8'h00;
      up_tx_pll_rst_d <= 8'h00;
    end else begin
      up_rx_pll_rst_d <= up_cpll_rst;
      up_tx_pll_rst_d <= up_qpll_rst;
    end
  end

  assign gt_refclk = qpll_ref_clk[NUM_OF_QUADS-1:0];
  assign gt_lcpll_rst = lcpll_pulse[NUM_OF_QUADS-1:0];
  assign up_qm_rx_powergood = up_powergood_s;
  assign up_qm_tx_powergood = up_powergood_s;

  genvar n;
  genvar q;
  genvar k;
  genvar g;

  generate
  for (q = 0; q < 8; q = q + 1) begin : g_lcpll_pulse
    always @(negedge up_rstn or posedge up_clk) begin
      if (up_rstn == 1'b0) begin
        lcpll_cnt[q] <= 7'd0;
        lcpll_req[q] <= 1'b0;
      end else begin
        if ((lcpll_req[q] | (RX_OWNS_LCPLL ? rx_mst[q] : tx_mst[q])) & up_powergood_s[q]) begin
          lcpll_cnt[q] <= 7'h7f;
          lcpll_req[q] <= 1'b0;
        end else begin
          if (RX_OWNS_LCPLL ? rx_mst[q] : tx_mst[q]) begin
            lcpll_req[q] <= 1'b1;
          end
          if (lcpll_cnt[q] != 7'd0) begin
            lcpll_cnt[q] <= lcpll_cnt[q] - 1'b1;
          end
        end
      end
    end
    assign lcpll_pulse[q] = &lcpll_cnt[q][6:4];
  end

  for (k = 0; k < NUM_OF_WIZARDS; k = k + 1) begin : g_wizard

    localparam [7:0] QUADS = wizard_quads(k);

    assign gt_iloreset[k] = ~&(lcpll_lock | ~QUADS);

  end

  for (g = 0; g < RX_NUM_OF_LINKS; g = g + 1) begin : g_rx_link

    localparam [7:0] WIZARDS = link_wizards(RX_LANE_LINK, RX_NUM_OF_LANES, g);

    assign rx_link_rst_done[g] = &(gt_rx_rst_done | ~WIZARDS[NUM_OF_WIZARDS-1:0]);

    BUFG_GT #(
      .SIM_DEVICE (SIM_DEVICE)
    ) i_bufg_gt (
      .CE (1'b1),
      .CEMASK (1'b0),
      .CLR (gt_rx_clr[g]),
      .CLRMASK (1'b0),
      .DIV (3'd0),
      .I (gt_rx_outclk[g]),
      .O (rx_link_clk[g]));

  end

  for (g = 0; g < TX_NUM_OF_LINKS; g = g + 1) begin : g_tx_link

    localparam [7:0] WIZARDS = link_wizards(TX_LANE_LINK, TX_NUM_OF_LANES, g);

    assign tx_link_rst_done[g] = &(gt_tx_rst_done | ~WIZARDS[NUM_OF_WIZARDS-1:0]);

    BUFG_GT #(
      .SIM_DEVICE (SIM_DEVICE)
    ) i_bufg_gt (
      .CE (1'b1),
      .CEMASK (1'b0),
      .CLR (gt_tx_clr[g]),
      .CLRMASK (1'b0),
      .DIV (3'd0),
      .I (gt_tx_outclk[g]),
      .O (tx_link_clk[g]));

  end

  for (n = 0; n < 32; n = n + 1) begin : g_lane

    localparam [3:0] RX_LINK = RX_LANE_LINK[n*4+:4];
    localparam [3:0] TX_LINK = TX_LANE_LINK[n*4+:4];

    if ((n < RX_NUM_OF_LANES) && (RX_LINK != 4'hf)) begin : g_rx_link_lane
      assign rx_lane_clk[n] = rx_link_clk[RX_LINK];
      assign rx_lane_rst_done[n] = rx_link_rst_done[RX_LINK];
    end else begin : g_rx_no_link_lane
      assign rx_lane_clk[n] = 1'b0;
      assign rx_lane_rst_done[n] = 1'b0;
    end

    if (RX_CLK_LANES[n] == 1'b1) begin : g_rx_clk_lane
      assign rx_clk_lane_clk[n] = rx_link_clk[clk_lane_link(RX_CLK_LANES, n)];
    end else begin : g_rx_no_clk_lane
      assign rx_clk_lane_clk[n] = 1'b0;
    end

    if ((n < TX_NUM_OF_LANES) && (TX_LINK != 4'hf)) begin : g_tx_link_lane
      assign tx_lane_clk[n] = tx_link_clk[TX_LINK];
      assign tx_lane_rst_done[n] = tx_link_rst_done[TX_LINK];
    end else begin : g_tx_no_link_lane
      assign tx_lane_clk[n] = 1'b0;
      assign tx_lane_rst_done[n] = 1'b0;
    end

    if (TX_CLK_LANES[n] == 1'b1) begin : g_tx_clk_lane
      assign tx_clk_lane_clk[n] = tx_link_clk[clk_lane_link(TX_CLK_LANES, n)];
    end else begin : g_tx_no_clk_lane
      assign tx_clk_lane_clk[n] = 1'b0;
    end

    if (n < NUM_OF_QUADS*4) begin : g_serial
      assign tx_p[n] = gt_txp[n];
      assign tx_n[n] = gt_txn[n];
    end else begin : g_no_serial
      assign tx_p[n] = 1'b0;
      assign tx_n[n] = 1'b0;
    end

    if (n < RX_NUM_OF_LANES) begin : g_rx

      // These up_clk registers drive asynchronous Wizard and GT ports (false
      // paths in util_adxcvr_constr.xdc)

      reg             up_ch_rxrst = 1'b1;
      reg     [ 2:0]  up_ch_rxrate = 3'd0;
      reg             up_ch_rxlpmen = 1'b0;
      reg     [ 3:0]  up_ch_rxprbssel = 4'd0;
      reg             up_ch_rxprbscntclr = 1'b1;
      reg             up_ch_rxprbscntreset = 1'b0;
      reg             up_rx_prbscntreset_d = 1'b1;
      reg             up_ch_rxeyescanreset = 1'b0;
      reg             up_ch_rxbufstatus_rst = 1'b1;
      reg     [ 4:0]  up_rx_prbscntreset_cnt = 5'd0;
      reg             up_rx_ready_int = 1'b0;
      reg             up_rx_mst_rst_d = 1'b1;
      reg             up_rx_mst_req = 1'b0;
      reg     [ 6:0]  up_rx_mst_cnt = 7'd0;

      wire    [63:0]  rx_data_s;
      wire    [ 3:0]  rx_charisk_s;
      wire    [ 3:0]  rx_disperr_s;
      wire    [ 3:0]  rx_notintable_s;
      wire    [DATA_PATH_WIDTH+3:0] rx_charisk_x;
      wire    [DATA_PATH_WIDTH+3:0] rx_disperr_x;
      wire    [DATA_PATH_WIDTH+3:0] rx_notintable_x;

      always @(negedge up_rstn or posedge up_clk) begin
        if (up_rstn == 1'b0) begin
          up_ch_rxrst <= 1'b1;
          up_ch_rxrate <= 3'd0;
          up_ch_rxlpmen <= 1'b0;
          up_ch_rxprbssel <= 4'd0;
          up_ch_rxprbscntclr <= 1'b1;
          up_ch_rxprbscntreset <= 1'b0;
          up_rx_prbscntreset_d <= 1'b1;
          up_rx_prbscntreset_cnt <= 5'd0;
          up_ch_rxeyescanreset <= 1'b0;
          up_ch_rxbufstatus_rst <= 1'b1;
          up_rx_ready_int <= 1'b0;
          up_rx_mst_rst_d <= 1'b1;
          up_rx_mst_req <= 1'b0;
          up_rx_mst_cnt <= 7'd0;
        end else begin
          up_ch_rxrst <= up_rx_rst[n];
          up_rx_mst_rst_d <= up_rx_rst[n];
          if ((up_rx_mst_req | ((RX_LINK != 4'hf) & rx_mst[n/4])) & up_powergood_s[n/4]) begin
            up_rx_mst_cnt <= 7'h7f;
            up_rx_mst_req <= 1'b0;
          end else begin
            if ((RX_LINK != 4'hf) & rx_mst[n/4]) begin
              up_rx_mst_req <= 1'b1;
            end
            if (up_rx_mst_cnt != 7'd0) begin
              up_rx_mst_cnt <= up_rx_mst_cnt - 1'b1;
            end
          end
          if (up_rx_rst[n] == 1'b1) begin
            up_ch_rxrate <= (up_rx_rate[n*3+:3] < RX_NUM_RATES) ? up_rx_rate[n*3+:3] : 3'd0;
          end
          up_ch_rxlpmen <= up_rx_lpm_dfe_n[n];
          up_ch_rxprbssel <= up_rx_prbssel[n*4+:4];
          up_ch_rxprbscntclr <= up_rx_prbscntreset[n];
          // A GTYE5 RX held in RXPRBSCNTRESET stops (no PMA reset done, no
          // RXOUTCLK), and the axi_adxcvr counter reset is a level that is set
          // out of reset, so the GT only gets a 16 cycle pulse when it is set.
          // AM002: RXPRBSCNTRESET must be Low while GTRXRESET resets the lane,
          // so it only reaches the GT once the lane is out of reset.
          up_rx_prbscntreset_d <= up_rx_prbscntreset[n];
          if (up_rx_prbscntreset[n] & ~up_rx_prbscntreset_d) begin
            up_rx_prbscntreset_cnt <= 5'd16;
          end else if (up_rx_prbscntreset_cnt != 5'd0) begin
            up_rx_prbscntreset_cnt <= up_rx_prbscntreset_cnt - 1'b1;
          end
          up_ch_rxprbscntreset <= (up_rx_prbscntreset_cnt != 5'd0) & ~up_rx_rst[n] &
            up_rx_rst_done_s[n];
          up_ch_rxeyescanreset <= up_rx_es_reset[n];
          up_ch_rxbufstatus_rst <= up_rx_bufstatus_rst[n];
          up_rx_ready_int <= up_rx_enb[n];
        end
      end

      // The Wizard still reports the done of the previous reset for a while
      // after a pulse, so the reset done is ignored for 128 cycles
      assign gt_rx_rst[n] = up_ch_rxrst;
      assign gt_rx_pll_rst[n] = &up_rx_mst_cnt[6:4];
      assign gt_rx_rate[n*8+:8] = {5'd0, up_ch_rxrate};
      assign up_rx_ready[n] = up_rx_ready_int;
      assign up_rx_rst_done[n] = up_rx_rst_done_s[n] & ~up_rx_mst_rst_d & ~up_rx_mst_req &
        (up_rx_mst_cnt == 7'd0);
      assign up_rx_pll_locked[n] = up_lcpll_lock_s[n/4];

      if (GTY) begin : g_gty

        // CH*_RXPRBSERR is not sticky

        reg           rx_prbserr_sticky = 1'b0;
        reg     [1:0] rx_bufstatus_sticky = 2'd0;
        wire          rx_prbscntreset_s;
        wire          rx_bufstatus_rst_s;

        sync_bits #(
          .NUM_OF_BITS (1)
        ) i_rx_sync_prbscntreset (
          .in_bits (up_ch_rxprbscntclr),
          .out_resetn (1'b1),
          .out_clk (rx_clk[n]),
          .out_bits (rx_prbscntreset_s));

        always @(posedge rx_clk[n]) begin
          if (rx_prbscntreset_s == 1'b1) begin
            rx_prbserr_sticky <= 1'b0;
          end else if (gt_rx_prbserr[n] == 1'b1) begin
            rx_prbserr_sticky <= 1'b1;
          end
        end

        sync_bits #(
          .NUM_OF_BITS (1)
        ) i_rx_sync_bufstatus_rst (
          .in_bits (up_ch_rxbufstatus_rst),
          .out_resetn (1'b1),
          .out_clk (rx_clk[n]),
          .out_bits (rx_bufstatus_rst_s));

        always @(posedge rx_clk[n]) begin
          if (rx_bufstatus_rst_s == 1'b1) begin
            rx_bufstatus_sticky <= 2'd0;
          end else begin
            if (gt_rx_bufstatus[n*3+:3] == 3'b101) begin
              rx_bufstatus_sticky[0] <= 1'b1;
            end
            if (gt_rx_bufstatus[n*3+:3] == 3'b110) begin
              rx_bufstatus_sticky[1] <= 1'b1;
            end
          end
        end

        sync_bits #(
          .NUM_OF_BITS (4)
        ) i_up_sync_rx_prbs (
          .in_bits ({rx_bufstatus_sticky, gt_rx_prbslocked[n], rx_prbserr_sticky}),
          .out_resetn (up_rstn),
          .out_clk (up_clk),
          .out_bits ({up_rx_bufstatus[n*2+:2], up_rx_prbslocked[n], up_rx_prbserr[n]}));

        assign gt_rx_lpmen[n] = up_ch_rxlpmen;
        assign gt_rx_prbssel[n*4+:4] = up_ch_rxprbssel;
        assign gt_rx_prbscntreset[n] = up_ch_rxprbscntreset;
        assign gt_rx_eyescanreset[n] = up_ch_rxeyescanreset;
        assign gt_rx_polarity[n] = RX_INVERT[n];

      end else begin : g_no_gty

        assign gt_rx_lpmen[n] = 1'b0;
        assign gt_rx_prbssel[n*4+:4] = 4'd0;
        assign gt_rx_prbscntreset[n] = 1'b0;
        assign gt_rx_eyescanreset[n] = 1'b0;
        assign gt_rx_polarity[n] = 1'b0;
        assign up_rx_prbserr[n] = 1'b0;
        assign up_rx_prbslocked[n] = 1'b0;
        assign up_rx_bufstatus[n*2+:2] = 2'd0;

      end

      jesd204_versal_gt_adapter_rx #(
        .TRANSCEIVER (TRANSCEIVER),
        .LINK_MODE (LINK_MODE)
      ) i_rx_adapter (
        .rxdata (gt_rx_data[n*GT_DATA_WIDTH+:GT_DATA_WIDTH]),
        .rxheader (gt_rx_header[n*6+:6]),
        .rxctrl0 (gt_rx_ctrl0[n*16+:16]),
        .rxctrl1 (gt_rx_ctrl1[n*16+:16]),
        .rxctrl2 (gt_rx_ctrl2[n*8+:8]),
        .rxctrl3 (gt_rx_ctrl3[n*8+:8]),
        .rxgearboxslip (gt_rx_gearboxslip[n]),
        .rxheadervalid (gt_rx_headervalid[n*2+:2]),
        .rxslide (gt_rx_slide[n]),
        .phy_clk (GTM_64B66B ? rx_lane_clk[n] : 1'b0),
        .phy_rstn ((XCVR_TYPE == 13) ? rx_lane_rst_done[n] : 1'b0),
        .rx_data (rx_data_s),
        .rx_charisk (rx_charisk_s),
        .rx_disperr (rx_disperr_s),
        .rx_notintable (rx_notintable_s),
        .rx_header (rx_header[n*2+:2]),
        .rx_block_sync (rx_block_sync[n]),
        .en_char_align (rx_calign[n]),
        .usr_clk (rx_clk[n]));

      assign rx_charisk_x = {{DATA_PATH_WIDTH{1'b0}}, rx_charisk_s};
      assign rx_disperr_x = {{DATA_PATH_WIDTH{1'b0}}, rx_disperr_s};
      assign rx_notintable_x = {{DATA_PATH_WIDTH{1'b0}}, rx_notintable_s};

      assign rx_data[n*DW+:DW] = rx_data_s[DW-1:0];
      assign rx_charisk[n*DATA_PATH_WIDTH+:DATA_PATH_WIDTH] = rx_charisk_x[DATA_PATH_WIDTH-1:0];
      assign rx_disperr[n*DATA_PATH_WIDTH+:DATA_PATH_WIDTH] = rx_disperr_x[DATA_PATH_WIDTH-1:0];
      assign rx_notintable[n*DATA_PATH_WIDTH+:DATA_PATH_WIDTH] = rx_notintable_x[DATA_PATH_WIDTH-1:0];

    end else begin : g_no_rx

      if (n < RX_LANES) begin : g_gt
        assign gt_rx_rst[n] = 1'b0;
        assign gt_rx_pll_rst[n] = 1'b0;
        assign gt_rx_rate[n*8+:8] = 8'd0;
        assign gt_rx_gearboxslip[n] = 1'b0;
        assign gt_rx_slide[n] = 1'b0;
        assign gt_rx_lpmen[n] = 1'b0;
        assign gt_rx_prbssel[n*4+:4] = 4'd0;
        assign gt_rx_prbscntreset[n] = 1'b0;
        assign gt_rx_eyescanreset[n] = 1'b0;
        assign gt_rx_polarity[n] = 1'b0;
      end

      assign up_rx_prbserr[n] = 1'b0;
      assign up_rx_prbslocked[n] = 1'b0;
      assign up_rx_bufstatus[n*2+:2] = 2'd0;
      assign up_rx_ready[n] = 1'b0;
      assign up_rx_rst_done[n] = 1'b0;
      assign up_rx_pll_locked[n] = 1'b0;
      assign rx_data[n*DW+:DW] = {DW{1'b0}};
      assign rx_charisk[n*DATA_PATH_WIDTH+:DATA_PATH_WIDTH] = {DATA_PATH_WIDTH{1'b0}};
      assign rx_disperr[n*DATA_PATH_WIDTH+:DATA_PATH_WIDTH] = {DATA_PATH_WIDTH{1'b0}};
      assign rx_notintable[n*DATA_PATH_WIDTH+:DATA_PATH_WIDTH] = {DATA_PATH_WIDTH{1'b0}};
      assign rx_header[n*2+:2] = 2'd0;
      assign rx_block_sync[n] = 1'b0;

    end

    if (n < TX_NUM_OF_LANES) begin : g_tx

      reg             up_ch_txrst = 1'b1;
      reg     [ 2:0]  up_ch_txrate = 3'd0;
      reg     [ 3:0]  up_ch_txprbssel = 4'd0;
      reg             up_tx_ready_int = 1'b0;
      reg             up_tx_mst_rst_d = 1'b1;
      reg             up_tx_mst_req = 1'b0;
      reg     [ 6:0]  up_tx_mst_cnt = 7'd0;

      wire    [DW+63:0]               tx_data_x;
      wire    [DATA_PATH_WIDTH+3:0]   tx_charisk_x;

      always @(negedge up_rstn or posedge up_clk) begin
        if (up_rstn == 1'b0) begin
          up_ch_txrst <= 1'b1;
          up_ch_txrate <= 3'd0;
          up_ch_txprbssel <= 4'd0;
          up_tx_ready_int <= 1'b0;
          up_tx_mst_rst_d <= 1'b1;
          up_tx_mst_req <= 1'b0;
          up_tx_mst_cnt <= 7'd0;
        end else begin
          up_ch_txrst <= up_tx_rst[n];
          up_tx_mst_rst_d <= up_tx_rst[n];
          if ((up_tx_mst_req | ((TX_LINK != 4'hf) & tx_mst[n/4])) & up_powergood_s[n/4]) begin
            up_tx_mst_cnt <= 7'h7f;
            up_tx_mst_req <= 1'b0;
          end else begin
            if ((TX_LINK != 4'hf) & tx_mst[n/4]) begin
              up_tx_mst_req <= 1'b1;
            end
            if (up_tx_mst_cnt != 7'd0) begin
              up_tx_mst_cnt <= up_tx_mst_cnt - 1'b1;
            end
          end
          if (up_tx_rst[n] == 1'b1) begin
            up_ch_txrate <= (up_tx_rate[n*3+:3] < TX_NUM_RATES) ? up_tx_rate[n*3+:3] : 3'd0;
          end
          up_ch_txprbssel <= up_tx_prbssel[n*4+:4];
          up_tx_ready_int <= up_tx_enb[n];
        end
      end

      assign gt_tx_rst[n] = up_ch_txrst;
      assign gt_tx_pll_rst[n] = &up_tx_mst_cnt[6:4];
      assign gt_tx_rate[n*8+:8] = {5'd0, up_ch_txrate};
      assign up_tx_ready[n] = up_tx_ready_int;
      assign up_tx_rst_done[n] = up_tx_rst_done_s[n] & ~up_tx_mst_rst_d & ~up_tx_mst_req &
        (up_tx_mst_cnt == 7'd0);
      assign up_tx_pll_locked[n] = up_lcpll_lock_s[n/4];

      assign gt_tx_prbssel[n*4+:4] = GTY ? up_ch_txprbssel : 4'd0;
      assign gt_tx_polarity[n] = GTY ? TX_INVERT[n] : 1'b0;

      // TXBUFSTATUS[1] stays set until the next TX reset, it needs no sticky
      if (GTY) begin : g_gty

        wire          up_tx_buferr_s;

        sync_bits #(
          .NUM_OF_BITS (1)
        ) i_up_sync_tx_bufstatus (
          .in_bits (gt_tx_bufstatus[n*2+1]),
          .out_resetn (up_rstn),
          .out_clk (up_clk),
          .out_bits (up_tx_buferr_s));

        assign up_tx_bufstatus[n*2+:2] = {2{up_tx_buferr_s}};

      end else begin : g_no_gty

        assign up_tx_bufstatus[n*2+:2] = 2'd0;

      end

      assign tx_data_x = {64'd0, tx_data[n*DW+:DW]};
      assign tx_charisk_x = {4'd0, tx_charisk[n*DATA_PATH_WIDTH+:DATA_PATH_WIDTH]};

      jesd204_versal_gt_adapter_tx #(
        .TRANSCEIVER (TRANSCEIVER),
        .LINK_MODE (LINK_MODE)
      ) i_tx_adapter (
        .txdata (gt_tx_data[n*GT_DATA_WIDTH+:GT_DATA_WIDTH]),
        .txheader (gt_tx_header[n*6+:6]),
        .txctrl0 (gt_tx_ctrl0[n*16+:16]),
        .txctrl1 (gt_tx_ctrl1[n*16+:16]),
        .txctrl2 (gt_tx_ctrl2[n*8+:8]),
        .phy_clk (GTM_64B66B ? tx_lane_clk[n] : 1'b0),
        .phy_rstn ((XCVR_TYPE == 13) ? tx_lane_rst_done[n] : 1'b0),
        .tx_data (tx_data_x[63:0]),
        .tx_header (tx_header[n*2+:2]),
        .tx_charisk (tx_charisk_x[3:0]),
        .usr_clk (tx_clk[n]));

    end else begin : g_no_tx

      if (n < TX_LANES) begin : g_gt
        assign gt_tx_rst[n] = 1'b0;
        assign gt_tx_pll_rst[n] = 1'b0;
        assign gt_tx_rate[n*8+:8] = 8'd0;
        assign gt_tx_data[n*GT_DATA_WIDTH+:GT_DATA_WIDTH] = {GT_DATA_WIDTH{1'b0}};
        assign gt_tx_header[n*6+:6] = 6'd0;
        assign gt_tx_ctrl0[n*16+:16] = 16'd0;
        assign gt_tx_ctrl1[n*16+:16] = 16'd0;
        assign gt_tx_ctrl2[n*8+:8] = 8'd0;
        assign gt_tx_prbssel[n*4+:4] = 4'd0;
        assign gt_tx_polarity[n] = 1'b0;
      end

      assign up_tx_ready[n] = 1'b0;
      assign up_tx_rst_done[n] = 1'b0;
      assign up_tx_pll_locked[n] = 1'b0;
      assign up_tx_bufstatus[n*2+:2] = 2'd0;

    end
  end

  for (q = 0; q < 8; q = q + 1) begin : g_quad

    localparam HAS_WIZARD = (q < NUM_OF_QUADS) && (QUAD_WIZARD[q*4+:4] != 4'hf);

    if (HAS_WIZARD) begin : g_wizard_quad
      assign lcpll_lock[q] = gt_lcpll_lock[q*2] & (QUAD_HSCLK1[q] ? gt_lcpll_lock[q*2+1] : 1'b1);
      assign powergood[q] = gt_powergood[QUAD_WIZARD[q*4+:4]];
    end else begin : g_no_wizard_quad
      assign lcpll_lock[q] = 1'b0;
      assign powergood[q] = 1'b1;
    end

    if (q < NUM_OF_QUADS) begin : g_qm

      util_adxcvr_versal_qm #(
        .HAS_WIZARD (HAS_WIZARD)
      ) i_qm (
        .up_clk (up_clk),
        .up_rstn (up_rstn),
        .up_qm_rx_enb (up_qm_rx_enb[q]),
        .up_qm_rx_addr (up_qm_rx_addr[q*16+:16]),
        .up_qm_rx_wr (up_qm_rx_wr[q]),
        .up_qm_rx_wdata (up_qm_rx_wdata[q*32+:32]),
        .up_qm_rx_rdata (up_qm_rx_rdata[q*32+:32]),
        .up_qm_rx_ready (up_qm_rx_ready[q]),
        .up_qm_rx_slverr (up_qm_rx_slverr[q]),
        .up_qm_tx_enb (up_qm_tx_enb[q]),
        .up_qm_tx_addr (up_qm_tx_addr[q*16+:16]),
        .up_qm_tx_wr (up_qm_tx_wr[q]),
        .up_qm_tx_wdata (up_qm_tx_wdata[q*32+:32]),
        .up_qm_tx_rdata (up_qm_tx_rdata[q*32+:32]),
        .up_qm_tx_ready (up_qm_tx_ready[q]),
        .up_qm_tx_slverr (up_qm_tx_slverr[q]),
        .m_axi_awaddr (gt_axi_awaddr[q*18+:18]),
        .m_axi_awvalid (gt_axi_awvalid[q]),
        .m_axi_awready (gt_axi_awready[q]),
        .m_axi_wdata (gt_axi_wdata[q*32+:32]),
        .m_axi_wvalid (gt_axi_wvalid[q]),
        .m_axi_wready (gt_axi_wready[q]),
        .m_axi_bresp (gt_axi_bresp[q*2+:2]),
        .m_axi_bvalid (gt_axi_bvalid[q]),
        .m_axi_bready (gt_axi_bready[q]),
        .m_axi_araddr (gt_axi_araddr[q*18+:18]),
        .m_axi_arvalid (gt_axi_arvalid[q]),
        .m_axi_arready (gt_axi_arready[q]),
        .m_axi_rdata (gt_axi_rdata[q*32+:32]),
        .m_axi_rresp (gt_axi_rresp[q*2+:2]),
        .m_axi_rvalid (gt_axi_rvalid[q]),
        .m_axi_rready (gt_axi_rready[q]));

    end else begin : g_no_qm

      assign up_qm_rx_rdata[q*32+:32] = 32'd0;
      assign up_qm_rx_ready[q] = 1'b0;
      assign up_qm_rx_slverr[q] = 1'b0;
      assign up_qm_tx_rdata[q*32+:32] = 32'd0;
      assign up_qm_tx_ready[q] = 1'b0;
      assign up_qm_tx_slverr[q] = 1'b0;

    end
  end
  endgenerate

endmodule
