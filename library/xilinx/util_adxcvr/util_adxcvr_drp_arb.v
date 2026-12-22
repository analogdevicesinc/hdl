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

// DRP arbiter for one transceiver channel. It shares the channel DRP port
// between the eye-scan engine (es) and the receive (rx) and transmit (tx)
// channel buses of axi_adxcvr. The priority is es, rx, tx. One access is
// outstanding at a time; the bus is released on the DRP ready.
//
// QUEUE_REQUESTS = 0: a request (enable pulse) that arrives while another
// access is in progress, or loses the arbitration, is dropped. This is the
// behaviour util_adxcvr has always had.
//
// QUEUE_REQUESTS = 1: such a request is held (address, direction and data
// latched at the enable pulse) and issued once the bus is free, so
// concurrent requesters never lose an access.

module util_adxcvr_drp_arb #(

  parameter   integer QUEUE_REQUESTS = 0
) (

  input               up_rstn,
  input               up_clk,

  // eye-scan

  input               up_es_enb,
  input       [11:0]  up_es_addr,
  input               up_es_wr,
  input       [15:0]  up_es_wdata,
  output      [15:0]  up_es_rdata,
  output              up_es_ready,

  // receive channel

  input               up_rx_enb,
  input       [11:0]  up_rx_addr,
  input               up_rx_wr,
  input       [15:0]  up_rx_wdata,
  output      [15:0]  up_rx_rdata,
  output              up_rx_ready,

  // transmit channel

  input               up_tx_enb,
  input       [11:0]  up_tx_addr,
  input               up_tx_wr,
  input       [15:0]  up_tx_wdata,
  output      [15:0]  up_tx_rdata,
  output              up_tx_ready,

  // transceiver drp

  output              up_drp_enb,
  output      [11:0]  up_drp_addr,
  output              up_drp_wr,
  output      [15:0]  up_drp_wdata,
  input       [15:0]  up_drp_rdata,
  input               up_drp_ready
);

  // internal registers

  reg     [15:0]  up_es_rdata_int = 'd0;
  reg             up_es_ready_int = 'd0;
  reg     [15:0]  up_rx_rdata_int = 'd0;
  reg             up_rx_ready_int = 'd0;
  reg     [15:0]  up_tx_rdata_int = 'd0;
  reg             up_tx_ready_int = 'd0;
  reg     [ 2:0]  up_sel_int = 'd0;
  reg             up_enb_int = 'd0;
  reg     [11:0]  up_addr_int = 'd0;
  reg             up_wr_int = 'd0;
  reg     [15:0]  up_wdata_int = 'd0;

  // internal signals

  wire            up_es_req_s;
  wire    [11:0]  up_es_addr_s;
  wire            up_es_wr_s;
  wire    [15:0]  up_es_wdata_s;
  wire            up_rx_req_s;
  wire    [11:0]  up_rx_addr_s;
  wire            up_rx_wr_s;
  wire    [15:0]  up_rx_wdata_s;
  wire            up_tx_req_s;
  wire    [11:0]  up_tx_addr_s;
  wire            up_tx_wr_s;
  wire    [15:0]  up_tx_wdata_s;
  wire            up_idle_s;

  // drp access

  assign up_es_rdata = up_es_rdata_int;
  assign up_es_ready = up_es_ready_int;
  assign up_rx_rdata = up_rx_rdata_int;
  assign up_rx_ready = up_rx_ready_int;
  assign up_tx_rdata = up_tx_rdata_int;
  assign up_tx_ready = up_tx_ready_int;

  assign up_drp_enb = up_enb_int;
  assign up_drp_addr = up_addr_int;
  assign up_drp_wr = up_wr_int;
  assign up_drp_wdata = up_wdata_int;

  assign up_idle_s = ~up_sel_int[2];

  // request queueing

  generate
  if (QUEUE_REQUESTS == 0) begin: g_direct

  assign up_es_req_s = up_es_enb;
  assign up_es_addr_s = up_es_addr;
  assign up_es_wr_s = up_es_wr;
  assign up_es_wdata_s = up_es_wdata;
  assign up_rx_req_s = up_rx_enb;
  assign up_rx_addr_s = up_rx_addr;
  assign up_rx_wr_s = up_rx_wr;
  assign up_rx_wdata_s = up_rx_wdata;
  assign up_tx_req_s = up_tx_enb;
  assign up_tx_addr_s = up_tx_addr;
  assign up_tx_wr_s = up_tx_wr;
  assign up_tx_wdata_s = up_tx_wdata;

  end else begin: g_queue

  reg             up_es_pend = 'd0;
  reg     [11:0]  up_es_addr_l = 'd0;
  reg             up_es_wr_l = 'd0;
  reg     [15:0]  up_es_wdata_l = 'd0;
  reg             up_rx_pend = 'd0;
  reg     [11:0]  up_rx_addr_l = 'd0;
  reg             up_rx_wr_l = 'd0;
  reg     [15:0]  up_rx_wdata_l = 'd0;
  reg             up_tx_pend = 'd0;
  reg     [11:0]  up_tx_addr_l = 'd0;
  reg             up_tx_wr_l = 'd0;
  reg     [15:0]  up_tx_wdata_l = 'd0;

  wire            up_es_gnt_s;
  wire            up_rx_gnt_s;
  wire            up_tx_gnt_s;

  // a held request takes precedence over a new pulse from the same source

  assign up_es_req_s = up_es_enb | up_es_pend;
  assign up_es_addr_s = (up_es_pend == 1'b1) ? up_es_addr_l : up_es_addr;
  assign up_es_wr_s = (up_es_pend == 1'b1) ? up_es_wr_l : up_es_wr;
  assign up_es_wdata_s = (up_es_pend == 1'b1) ? up_es_wdata_l : up_es_wdata;
  assign up_rx_req_s = up_rx_enb | up_rx_pend;
  assign up_rx_addr_s = (up_rx_pend == 1'b1) ? up_rx_addr_l : up_rx_addr;
  assign up_rx_wr_s = (up_rx_pend == 1'b1) ? up_rx_wr_l : up_rx_wr;
  assign up_rx_wdata_s = (up_rx_pend == 1'b1) ? up_rx_wdata_l : up_rx_wdata;
  assign up_tx_req_s = up_tx_enb | up_tx_pend;
  assign up_tx_addr_s = (up_tx_pend == 1'b1) ? up_tx_addr_l : up_tx_addr;
  assign up_tx_wr_s = (up_tx_pend == 1'b1) ? up_tx_wr_l : up_tx_wr;
  assign up_tx_wdata_s = (up_tx_pend == 1'b1) ? up_tx_wdata_l : up_tx_wdata;

  assign up_es_gnt_s = up_idle_s & up_es_req_s;
  assign up_rx_gnt_s = up_idle_s & up_rx_req_s & ~up_es_req_s;
  assign up_tx_gnt_s = up_idle_s & up_tx_req_s & ~up_es_req_s & ~up_rx_req_s;

  always @(negedge up_rstn or posedge up_clk) begin
    if (up_rstn == 1'b0) begin
      up_es_pend <= 1'd0;
      up_es_addr_l <= 12'd0;
      up_es_wr_l <= 1'd0;
      up_es_wdata_l <= 16'd0;
      up_rx_pend <= 1'd0;
      up_rx_addr_l <= 12'd0;
      up_rx_wr_l <= 1'd0;
      up_rx_wdata_l <= 16'd0;
      up_tx_pend <= 1'd0;
      up_tx_addr_l <= 12'd0;
      up_tx_wr_l <= 1'd0;
      up_tx_wdata_l <= 16'd0;
    end else begin
      if (up_es_gnt_s == 1'b1) begin
        up_es_pend <= 1'b0;
      end else if ((up_es_enb == 1'b1) && (up_es_pend == 1'b0)) begin
        up_es_pend <= 1'b1;
        up_es_addr_l <= up_es_addr;
        up_es_wr_l <= up_es_wr;
        up_es_wdata_l <= up_es_wdata;
      end
      if (up_rx_gnt_s == 1'b1) begin
        up_rx_pend <= 1'b0;
      end else if ((up_rx_enb == 1'b1) && (up_rx_pend == 1'b0)) begin
        up_rx_pend <= 1'b1;
        up_rx_addr_l <= up_rx_addr;
        up_rx_wr_l <= up_rx_wr;
        up_rx_wdata_l <= up_rx_wdata;
      end
      if (up_tx_gnt_s == 1'b1) begin
        up_tx_pend <= 1'b0;
      end else if ((up_tx_enb == 1'b1) && (up_tx_pend == 1'b0)) begin
        up_tx_pend <= 1'b1;
        up_tx_addr_l <= up_tx_addr;
        up_tx_wr_l <= up_tx_wr;
        up_tx_wdata_l <= up_tx_wdata;
      end
    end
  end

  end
  endgenerate

  // arbitration

  always @(negedge up_rstn or posedge up_clk) begin
    if (up_rstn == 1'b0) begin
      up_es_rdata_int <= 15'd0;
      up_es_ready_int <= 1'd0;
      up_rx_rdata_int <= 15'd0;
      up_rx_ready_int <= 1'd0;
      up_tx_rdata_int <= 15'd0;
      up_tx_ready_int <= 1'd0;
      up_sel_int <= 3'd0;
      up_enb_int <= 1'd0;
      up_addr_int <= 12'd0;
      up_wr_int <= 1'd0;
      up_wdata_int <= 15'd0;
    end else begin
      if (up_sel_int == 3'b100) begin
        up_es_rdata_int <= up_drp_rdata;
        up_es_ready_int <= up_drp_ready;
      end else begin
        up_es_rdata_int <= 15'd0;
        up_es_ready_int <= 1'd0;
      end
      if (up_sel_int == 3'b101) begin
        up_rx_rdata_int <= up_drp_rdata;
        up_rx_ready_int <= up_drp_ready;
      end else begin
        up_rx_rdata_int <= 15'd0;
        up_rx_ready_int <= 1'd0;
      end
      if (up_sel_int == 3'b110) begin
        up_tx_rdata_int <= up_drp_rdata;
        up_tx_ready_int <= up_drp_ready;
      end else begin
        up_tx_rdata_int <= 15'd0;
        up_tx_ready_int <= 1'd0;
      end
      if (up_sel_int[2] == 1'b1) begin
        if (up_drp_ready == 1'b1) begin
          up_sel_int <= 3'b000;
        end
        up_enb_int <= 1'b0;
        up_addr_int <= 12'd0;
        up_wr_int <= 1'd0;
        up_wdata_int <= 15'd0;
      end else if (up_es_req_s == 1'b1) begin
        up_sel_int <= 3'b100;
        up_enb_int <= 1'b1;
        up_addr_int <= up_es_addr_s;
        up_wr_int <= up_es_wr_s;
        up_wdata_int <= up_es_wdata_s;
      end else if (up_rx_req_s == 1'b1) begin
        up_sel_int <= 3'b101;
        up_enb_int <= 1'b1;
        up_addr_int <= up_rx_addr_s;
        up_wr_int <= up_rx_wr_s;
        up_wdata_int <= up_rx_wdata_s;
      end else if (up_tx_req_s == 1'b1) begin
        up_sel_int <= 3'b110;
        up_enb_int <= 1'b1;
        up_addr_int <= up_tx_addr_s;
        up_wr_int <= up_tx_wr_s;
        up_wdata_int <= up_tx_wdata_s;
      end else begin
        up_sel_int <= 3'b000;
        up_enb_int <= 1'b0;
        up_addr_int <= 12'd0;
        up_wr_int <= 1'd0;
        up_wdata_int <= 15'd0;
      end
    end
  end

endmodule
