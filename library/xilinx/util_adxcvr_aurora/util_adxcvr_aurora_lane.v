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

`timescale 1ns/1ps

// One lane of util_adxcvr_aurora: DRP arbitration, PRBS clock domain
// crossings and status synchronization.

module util_adxcvr_aurora_lane #(

  // 0: the DRP runs on up_clk; 1: it runs on drp_clk
  parameter   integer DRP_CLK_ASYNC = 0,
  // clean RX words (with a PRBS selected) before the checker reports lock
  parameter   integer PRBS_LOCK_CYCLES_LOG2 = 10
) (

  input           up_rstn,
  input           up_clk,

  // axi_adxcvr side

  input           up_es_enb,
  input   [11:0]  up_es_addr,
  input           up_es_wr,
  input   [15:0]  up_es_wdata,
  output  [15:0]  up_es_rdata,
  output          up_es_ready,
  input           up_es_reset,

  input           up_ch_enb,
  input   [11:0]  up_ch_addr,
  input           up_ch_wr,
  input   [15:0]  up_ch_wdata,
  output  [15:0]  up_ch_rdata,
  output          up_ch_ready,

  input   [ 3:0]  up_ch_prbssel,
  input           up_ch_prbsforceerr,
  input           up_ch_prbscntreset,
  output          up_ch_prbserr,
  output          up_ch_prbslocked,
  output          up_ch_rst_done,
  output          up_ch_pll_locked,
  input           up_ch_lpm_dfe_n,

  // core side

  input           tx_clk,
  input           rx_clk,
  input           drp_clk,

  output          gt_drpen,
  output          gt_drpwe,
  output  [11:0]  gt_drpaddr,
  output  [15:0]  gt_drpdi,
  input   [15:0]  gt_drpdo,
  input           gt_drprdy,

  output  [ 3:0]  gt_txprbssel,
  output  [ 3:0]  gt_rxprbssel,
  output          gt_txprbsforceerr,
  output          gt_rxprbscntreset,
  output          gt_rxdfelpmreset,
  input           gt_rxprbserr,
  input           gt_rxresetdone,
  input           gt_txresetdone,
  input           gt_pll_lock
);

  // internal registers

  reg                               rx_prbserr_sticky = 1'b0;
  reg                               tx_prbsforceerr_d = 1'b0;
  reg                               up_lpm_dfe_n_d = 1'b0;
  reg     [ 4:0]                    up_dfelpmreset_cnt = 5'd0;
  reg     [PRBS_LOCK_CYCLES_LOG2:0] rx_prbs_clean_cnt = 'd0;
  (* ASYNC_REG = "TRUE" *)
  reg     [ 1:0]                    rx_prbs_rst = 2'b11;

  // internal signals

  wire                              tx_prbsforceerr_s;
  wire                              rx_prbslocked_s;
  wire                              up_drp_enb_s;
  wire    [11:0]                    up_drp_addr_s;
  wire                              up_drp_wr_s;
  wire    [15:0]                    up_drp_wdata_s;
  wire    [15:0]                    up_drp_rdata_s;
  wire                              up_drp_ready_s;

  // drp: the eye-scan engine and the channel bus share the native port

  util_adxcvr_drp_arb #(
    .QUEUE_REQUESTS (1)
  ) i_drp_arb (
    .up_rstn (up_rstn),
    .up_clk (up_clk),
    .up_es_enb (up_es_enb),
    .up_es_addr (up_es_addr),
    .up_es_wr (up_es_wr),
    .up_es_wdata (up_es_wdata),
    .up_es_rdata (up_es_rdata),
    .up_es_ready (up_es_ready),
    .up_rx_enb (up_ch_enb),
    .up_rx_addr (up_ch_addr),
    .up_rx_wr (up_ch_wr),
    .up_rx_wdata (up_ch_wdata),
    .up_rx_rdata (up_ch_rdata),
    .up_rx_ready (up_ch_ready),
    .up_tx_enb (1'b0),
    .up_tx_addr (12'd0),
    .up_tx_wr (1'b0),
    .up_tx_wdata (16'd0),
    .up_tx_rdata (),
    .up_tx_ready (),
    .up_drp_enb (up_drp_enb_s),
    .up_drp_addr (up_drp_addr_s),
    .up_drp_wr (up_drp_wr_s),
    .up_drp_wdata (up_drp_wdata_s),
    .up_drp_rdata (up_drp_rdata_s),
    .up_drp_ready (up_drp_ready_s));

  // drp clock domain

  generate
  if (DRP_CLK_ASYNC == 0) begin: g_drp_sync

  assign gt_drpen = up_drp_enb_s;
  assign gt_drpaddr = up_drp_addr_s;
  assign gt_drpwe = up_drp_wr_s;
  assign gt_drpdi = up_drp_wdata_s;
  assign up_drp_rdata_s = gt_drpdo;
  assign up_drp_ready_s = gt_drprdy;

  end else begin: g_drp_async

  // The arbiter keeps one access outstanding until its ready, so the held
  // request (and the held response) is stable while its toggle crosses.

  reg             up_drp_req_toggle = 1'b0;
  reg     [28:0]  up_drp_req_cdc_hold = 29'd0;
  reg             up_drp_ack_toggle_d = 1'b0;
  reg     [15:0]  up_drp_rdata_int = 16'd0;
  reg             up_drp_ready_int = 1'b0;
  reg             drp_req_toggle_d = 1'b0;
  reg             drp_enb_int = 1'b0;
  reg     [11:0]  drp_addr_int = 12'd0;
  reg             drp_wr_int = 1'b0;
  reg     [15:0]  drp_wdata_int = 16'd0;
  reg             drp_ack_toggle = 1'b0;
  reg     [15:0]  drp_rdata_cdc_hold = 16'd0;

  wire            drp_req_toggle_s;
  wire            up_drp_ack_toggle_s;

  always @(posedge up_clk) begin
    if (up_drp_enb_s == 1'b1) begin
      up_drp_req_cdc_hold <= {up_drp_addr_s, up_drp_wr_s, up_drp_wdata_s};
      up_drp_req_toggle <= ~up_drp_req_toggle;
    end
  end

  sync_bits #(
    .NUM_OF_BITS (1)
  ) i_sync_bits_drp_req (
    .in_bits (up_drp_req_toggle),
    .out_resetn (1'b1),
    .out_clk (drp_clk),
    .out_bits (drp_req_toggle_s));

  always @(posedge drp_clk) begin
    drp_req_toggle_d <= drp_req_toggle_s;
    drp_enb_int <= drp_req_toggle_s ^ drp_req_toggle_d;
    if ((drp_req_toggle_s ^ drp_req_toggle_d) == 1'b1) begin
      {drp_addr_int, drp_wr_int, drp_wdata_int} <= up_drp_req_cdc_hold;
    end
    if (gt_drprdy == 1'b1) begin
      drp_rdata_cdc_hold <= gt_drpdo;
      drp_ack_toggle <= ~drp_ack_toggle;
    end
  end

  assign gt_drpen = drp_enb_int;
  assign gt_drpaddr = drp_addr_int;
  assign gt_drpwe = drp_wr_int;
  assign gt_drpdi = drp_wdata_int;

  sync_bits #(
    .NUM_OF_BITS (1)
  ) i_sync_bits_drp_ack (
    .in_bits (drp_ack_toggle),
    .out_resetn (1'b1),
    .out_clk (up_clk),
    .out_bits (up_drp_ack_toggle_s));

  always @(posedge up_clk) begin
    up_drp_ack_toggle_d <= up_drp_ack_toggle_s;
    up_drp_ready_int <= up_drp_ack_toggle_s ^ up_drp_ack_toggle_d;
    if ((up_drp_ack_toggle_s ^ up_drp_ack_toggle_d) == 1'b1) begin
      up_drp_rdata_int <= drp_rdata_cdc_hold;
    end
  end

  assign up_drp_rdata_s = up_drp_rdata_int;
  assign up_drp_ready_s = up_drp_ready_int;

  end
  endgenerate

  // status

  sync_bits #(
    .NUM_OF_BITS (2)
  ) i_sync_bits_status (
    .in_bits ({gt_pll_lock,
               gt_rxresetdone & gt_txresetdone}),
    .out_resetn (up_rstn),
    .out_clk (up_clk),
    .out_bits ({up_ch_pll_locked,
                up_ch_rst_done}));

  // tx prbs (TXUSRCLK2 domain). Software sets and clears the force error
  // bit in two register writes; the GT inserts errors for every TXUSRCLK2
  // cycle TXPRBSFORCEERR is high, so drive it for one cycle per rising edge
  // of the bit.

  sync_bits #(
    .NUM_OF_BITS (5)
  ) i_sync_bits_tx_prbs_in (
    .in_bits ({up_ch_prbssel,
               up_ch_prbsforceerr}),
    .out_resetn (1'b1),
    .out_clk (tx_clk),
    .out_bits ({gt_txprbssel,
                tx_prbsforceerr_s}));

  always @(posedge tx_clk) begin
    tx_prbsforceerr_d <= tx_prbsforceerr_s;
  end

  assign gt_txprbsforceerr = tx_prbsforceerr_s & ~tx_prbsforceerr_d;

  // rx prbs (RXUSRCLK2 domain)

  sync_bits #(
    .NUM_OF_BITS (5)
  ) i_sync_bits_rx_prbs_in (
    .in_bits ({up_ch_prbssel,
               up_ch_prbscntreset}),
    .out_resetn (1'b1),
    .out_clk (rx_clk),
    .out_bits ({gt_rxprbssel,
                gt_rxprbscntreset}));

  // The core does not bring out RXPRBSLOCKED. As RXPRBSLOCKED, report lock
  // once the checker has seen 2^PRBS_LOCK_CYCLES_LOG2 consecutive clean
  // words with a pattern selected, and keep it until a counter reset, an RX
  // reset or no pattern. As RX_PRBS_ERR_CNT, which counts only while
  // RXPRBSLOCKED is set (and is cleared by an RX reset), the sticky error only
  // takes errors while locked: RXPRBSERR also reports the mismatches of the
  // checker while it acquires the pattern, after each pattern change, counter
  // reset or RX reset. The RX user clock may stop during an RX reset, so the
  // reset done is taken as an asynchronous reset.

  always @(posedge rx_clk or negedge gt_rxresetdone) begin
    if (gt_rxresetdone == 1'b0) begin
      rx_prbs_rst <= 2'b11;
    end else begin
      rx_prbs_rst <= {rx_prbs_rst[0], 1'b0};
    end
  end

  assign rx_prbslocked_s = rx_prbs_clean_cnt[PRBS_LOCK_CYCLES_LOG2];

  always @(posedge rx_clk) begin
    if ((gt_rxprbssel == 4'd0) || (gt_rxprbscntreset == 1'b1) ||
      (rx_prbs_rst[1] == 1'b1)) begin
      rx_prbs_clean_cnt <= 'd0;
    end else if ((gt_rxprbserr == 1'b1) && (rx_prbslocked_s == 1'b0)) begin
      rx_prbs_clean_cnt <= 'd0;
    end else if (rx_prbslocked_s == 1'b0) begin
      rx_prbs_clean_cnt <= rx_prbs_clean_cnt + 1'b1;
    end
  end

  always @(posedge rx_clk) begin
    if (gt_rxprbscntreset == 1'b1) begin
      rx_prbserr_sticky <= 1'b0;
    end else if ((gt_rxprbserr == 1'b1) && (rx_prbslocked_s == 1'b1) &&
      (rx_prbs_rst[1] == 1'b0)) begin
      rx_prbserr_sticky <= 1'b1;
    end
  end

  sync_bits #(
    .NUM_OF_BITS (2)
  ) i_sync_bits_rx_prbs_out (
    .in_bits ({rx_prbslocked_s,
               rx_prbserr_sticky}),
    .out_resetn (up_rstn),
    .out_clk (up_clk),
    .out_bits ({up_ch_prbslocked,
                up_ch_prbserr}));

  // The equalizer mode (gt_rxlpmen) follows up_ch_lpm_dfe_n directly; reset
  // the equalizer for 16 up_clk cycles after each change (RXDFELPMRESET).

  always @(negedge up_rstn or posedge up_clk) begin
    if (up_rstn == 1'b0) begin
      up_lpm_dfe_n_d <= 1'b0;
      up_dfelpmreset_cnt <= 5'd0;
    end else begin
      up_lpm_dfe_n_d <= up_ch_lpm_dfe_n;
      if (up_lpm_dfe_n_d != up_ch_lpm_dfe_n) begin
        up_dfelpmreset_cnt <= 5'h10;
      end else if (up_dfelpmreset_cnt[4] == 1'b1) begin
        up_dfelpmreset_cnt <= up_dfelpmreset_cnt + 1'b1;
      end
    end
  end

  assign gt_rxdfelpmreset = up_dfelpmreset_cnt[4];

endmodule
