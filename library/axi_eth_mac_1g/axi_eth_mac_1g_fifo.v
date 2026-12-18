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

// 1G ethernet MAC (eth_mac_1g, Corundum) with asynchronous frame FIFOs to a
// 32 bit AXI stream in the logic clock domain. Same configuration as the
// eth_mac_1g_fifo wrapper found next to the MAC, except that the receive FIFO
// is fed a valid keep: the width converter in axis_async_fifo_adapter copies
// the input keep into every output byte lane.

module axi_eth_mac_1g_fifo #(

  parameter   TX_FIFO_DEPTH = 4096,
  parameter   RX_FIFO_DEPTH = 16384
) (

  // gmii interface

  input                   gmii_clk,
  input                   gmii_rst,
  input                   gmii_clk_en,
  output      [ 7:0]      gmii_txd,
  output                  gmii_tx_en,
  output                  gmii_tx_er,
  input       [ 7:0]      gmii_rxd,
  input                   gmii_rx_dv,
  input                   gmii_rx_er,

  // configuration (gmii clock domain)

  input                   cfg_tx_enable,
  input                   cfg_rx_enable,

  // logic clock domain

  input                   clk,
  input                   rst,

  // tx stream

  input       [31:0]      s_axis_tdata,
  input       [ 3:0]      s_axis_tkeep,
  input                   s_axis_tvalid,
  output                  s_axis_tready,
  input                   s_axis_tlast,

  // rx stream

  output      [31:0]      m_axis_tdata,
  output      [ 3:0]      m_axis_tkeep,
  output                  m_axis_tvalid,
  input                   m_axis_tready,
  output                  m_axis_tlast
);

  // internal signals

  wire        [ 7:0]      tx_mac_tdata_s;
  wire                    tx_mac_tvalid_s;
  wire                    tx_mac_tready_s;
  wire                    tx_mac_tlast_s;
  wire                    tx_mac_tuser_s;
  wire        [ 7:0]      rx_mac_tdata_s;
  wire                    rx_mac_tvalid_s;
  wire                    rx_mac_tlast_s;
  wire                    rx_mac_tuser_s;

  // mac, no flow control and no timestamping

  eth_mac_1g #(
    .ENABLE_PADDING (1),
    .MIN_FRAME_LENGTH (64)
  ) i_mac (
    .rx_clk (gmii_clk),
    .rx_rst (gmii_rst),
    .tx_clk (gmii_clk),
    .tx_rst (gmii_rst),
    .tx_axis_tdata (tx_mac_tdata_s),
    .tx_axis_tvalid (tx_mac_tvalid_s),
    .tx_axis_tready (tx_mac_tready_s),
    .tx_axis_tlast (tx_mac_tlast_s),
    .tx_axis_tuser (tx_mac_tuser_s),
    .rx_axis_tdata (rx_mac_tdata_s),
    .rx_axis_tvalid (rx_mac_tvalid_s),
    .rx_axis_tlast (rx_mac_tlast_s),
    .rx_axis_tuser (rx_mac_tuser_s),
    .gmii_rxd (gmii_rxd),
    .gmii_rx_dv (gmii_rx_dv),
    .gmii_rx_er (gmii_rx_er),
    .gmii_txd (gmii_txd),
    .gmii_tx_en (gmii_tx_en),
    .gmii_tx_er (gmii_tx_er),
    .tx_ptp_ts (96'd0),
    .rx_ptp_ts (96'd0),
    .tx_axis_ptp_ts (),
    .tx_axis_ptp_ts_tag (),
    .tx_axis_ptp_ts_valid (),
    .tx_lfc_req (1'b0),
    .tx_lfc_resend (1'b0),
    .rx_lfc_en (1'b0),
    .rx_lfc_req (),
    .rx_lfc_ack (1'b0),
    .tx_pfc_req (8'd0),
    .tx_pfc_resend (1'b0),
    .rx_pfc_en (8'd0),
    .rx_pfc_req (),
    .rx_pfc_ack (8'd0),
    .tx_lfc_pause_en (1'b0),
    .tx_pause_req (1'b0),
    .tx_pause_ack (),
    .rx_clk_enable (gmii_clk_en),
    .tx_clk_enable (gmii_clk_en),
    .rx_mii_select (1'b0),
    .tx_mii_select (1'b0),
    .tx_start_packet (),
    .tx_error_underflow (),
    .rx_start_packet (),
    .rx_error_bad_frame (),
    .rx_error_bad_fcs (),
    .stat_tx_mcf (),
    .stat_rx_mcf (),
    .stat_tx_lfc_pkt (),
    .stat_tx_lfc_xon (),
    .stat_tx_lfc_xoff (),
    .stat_tx_lfc_paused (),
    .stat_tx_pfc_pkt (),
    .stat_tx_pfc_xon (),
    .stat_tx_pfc_xoff (),
    .stat_tx_pfc_paused (),
    .stat_rx_lfc_pkt (),
    .stat_rx_lfc_xon (),
    .stat_rx_lfc_xoff (),
    .stat_rx_lfc_paused (),
    .stat_rx_pfc_pkt (),
    .stat_rx_pfc_xon (),
    .stat_rx_pfc_xoff (),
    .stat_rx_pfc_paused (),
    .cfg_ifg (8'd12),
    .cfg_tx_enable (cfg_tx_enable),
    .cfg_rx_enable (cfg_rx_enable),
    .cfg_mcf_rx_eth_dst_mcast (48'd0),
    .cfg_mcf_rx_check_eth_dst_mcast (1'b0),
    .cfg_mcf_rx_eth_dst_ucast (48'd0),
    .cfg_mcf_rx_check_eth_dst_ucast (1'b0),
    .cfg_mcf_rx_eth_src (48'd0),
    .cfg_mcf_rx_check_eth_src (1'b0),
    .cfg_mcf_rx_eth_type (16'd0),
    .cfg_mcf_rx_opcode_lfc (16'd0),
    .cfg_mcf_rx_check_opcode_lfc (1'b0),
    .cfg_mcf_rx_opcode_pfc (16'd0),
    .cfg_mcf_rx_check_opcode_pfc (1'b0),
    .cfg_mcf_rx_forward (1'b0),
    .cfg_mcf_rx_enable (1'b0),
    .cfg_tx_lfc_eth_dst (48'd0),
    .cfg_tx_lfc_eth_src (48'd0),
    .cfg_tx_lfc_eth_type (16'd0),
    .cfg_tx_lfc_opcode (16'd0),
    .cfg_tx_lfc_en (1'b0),
    .cfg_tx_lfc_quanta (16'd0),
    .cfg_tx_lfc_refresh (16'd0),
    .cfg_tx_pfc_eth_dst (48'd0),
    .cfg_tx_pfc_eth_src (48'd0),
    .cfg_tx_pfc_eth_type (16'd0),
    .cfg_tx_pfc_opcode (16'd0),
    .cfg_tx_pfc_en (1'b0),
    .cfg_tx_pfc_quanta (128'd0),
    .cfg_tx_pfc_refresh (128'd0),
    .cfg_rx_lfc_opcode (16'd0),
    .cfg_rx_lfc_en (1'b0),
    .cfg_rx_pfc_opcode (16'd0),
    .cfg_rx_pfc_en (1'b0));

  // tx frame fifo, 32 bit stream to the mac byte stream

  axis_async_fifo_adapter #(
    .DEPTH (TX_FIFO_DEPTH),
    .S_DATA_WIDTH (32),
    .S_KEEP_ENABLE (1),
    .S_KEEP_WIDTH (4),
    .M_DATA_WIDTH (8),
    .M_KEEP_ENABLE (0),
    .ID_ENABLE (0),
    .DEST_ENABLE (0),
    .USER_ENABLE (1),
    .USER_WIDTH (1),
    .RAM_PIPELINE (1),
    .FRAME_FIFO (1),
    .USER_BAD_FRAME_VALUE (1'b1),
    .USER_BAD_FRAME_MASK (1'b1),
    .DROP_OVERSIZE_FRAME (1),
    .DROP_BAD_FRAME (1),
    .DROP_WHEN_FULL (0)
  ) i_tx_fifo (
    .s_clk (clk),
    .s_rst (rst),
    .s_axis_tdata (s_axis_tdata),
    .s_axis_tkeep (s_axis_tkeep),
    .s_axis_tvalid (s_axis_tvalid),
    .s_axis_tready (s_axis_tready),
    .s_axis_tlast (s_axis_tlast),
    .s_axis_tid (8'd0),
    .s_axis_tdest (8'd0),
    .s_axis_tuser (1'b0),
    .m_clk (gmii_clk),
    .m_rst (gmii_rst),
    .m_axis_tdata (tx_mac_tdata_s),
    .m_axis_tkeep (),
    .m_axis_tvalid (tx_mac_tvalid_s),
    .m_axis_tready (tx_mac_tready_s),
    .m_axis_tlast (tx_mac_tlast_s),
    .m_axis_tid (),
    .m_axis_tdest (),
    .m_axis_tuser (tx_mac_tuser_s),
    .s_status_overflow (),
    .s_status_bad_frame (),
    .s_status_good_frame (),
    .m_status_overflow (),
    .m_status_bad_frame (),
    .m_status_good_frame ());

  // rx frame fifo, bad frames are dropped

  axis_async_fifo_adapter #(
    .DEPTH (RX_FIFO_DEPTH),
    .S_DATA_WIDTH (8),
    .S_KEEP_ENABLE (0),
    .M_DATA_WIDTH (32),
    .M_KEEP_ENABLE (1),
    .M_KEEP_WIDTH (4),
    .ID_ENABLE (0),
    .DEST_ENABLE (0),
    .USER_ENABLE (1),
    .USER_WIDTH (1),
    .RAM_PIPELINE (1),
    .FRAME_FIFO (1),
    .USER_BAD_FRAME_VALUE (1'b1),
    .USER_BAD_FRAME_MASK (1'b1),
    .DROP_OVERSIZE_FRAME (1),
    .DROP_BAD_FRAME (1),
    .DROP_WHEN_FULL (1)
  ) i_rx_fifo (
    .s_clk (gmii_clk),
    .s_rst (gmii_rst),
    .s_axis_tdata (rx_mac_tdata_s),
    .s_axis_tkeep (1'b1),
    .s_axis_tvalid (rx_mac_tvalid_s),
    .s_axis_tready (),
    .s_axis_tlast (rx_mac_tlast_s),
    .s_axis_tid (8'd0),
    .s_axis_tdest (8'd0),
    .s_axis_tuser (rx_mac_tuser_s),
    .m_clk (clk),
    .m_rst (rst),
    .m_axis_tdata (m_axis_tdata),
    .m_axis_tkeep (m_axis_tkeep),
    .m_axis_tvalid (m_axis_tvalid),
    .m_axis_tready (m_axis_tready),
    .m_axis_tlast (m_axis_tlast),
    .m_axis_tid (),
    .m_axis_tdest (),
    .m_axis_tuser (),
    .s_status_overflow (),
    .s_status_bad_frame (),
    .s_status_good_frame (),
    .m_status_overflow (),
    .m_status_bad_frame (),
    .m_status_good_frame ());

endmodule
