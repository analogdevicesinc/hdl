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

// Connects axi_adxcvr to the transceivers of a core that owns them, such as
// the Aurora 64B66B core built with TransceiverControl = true and the native
// DRP interface. The axi_adxcvr side has the same ports (names and widths)
// as util_adxcvr, so the up_cm/up_es/up_ch buses connect by interface. The
// core keeps ownership of the transceiver reset and clocking: up_ch_rst,
// up_ch_user_ready and the rate/clock selects are ignored.
//
// Per lane:
//   - the eye-scan (up_es) and channel (up_ch) DRP buses share the core's
//     native DRP port through util_adxcvr_drp_arb, with request queueing,
//   - PRBS select/force-error/counter-reset cross into the core's TX and RX
//     user clock domains, the PRBS error comes back as a sticky bit,
//   - loopback, eye-scan reset, LPM/DFE select and the TX driver settings are
//     passed through (these transceiver ports are asynchronous).
//
// The common (QPLL) DRP bus is answered with zero, the core does not expose
// its QPLL DRP.
//
// The core clocks its DRP with init_clk. With DRP_CLK_ASYNC = 0 that must be
// up_clk; with DRP_CLK_ASYNC = 1 it is drp_clk and the DRP accesses cross
// clock domains in the adapter. (Aurora requires init_clk not to be faster
// than its user clock, e.g. 97.66 MHz at 6.25 Gbps.)

module util_adxcvr_aurora #(

  parameter   integer NUM_OF_LANES = 1,
  parameter   integer XCVR_TYPE = 8,
  parameter   integer DRP_ADDR_WIDTH = 10,
  // 0: the core DRP (init_clk) runs on up_clk; 1: it runs on drp_clk
  parameter   integer DRP_CLK_ASYNC = 0
) (

  // axi_adxcvr side

  input           up_rstn,
  input           up_clk,

  input           up_cm_enb_0,
  input   [11:0]  up_cm_addr_0,
  input           up_cm_wr_0,
  input   [15:0]  up_cm_wdata_0,
  output  [15:0]  up_cm_rdata_0,
  output          up_cm_ready_0,

  input           up_es_enb_0,
  input   [11:0]  up_es_addr_0,
  input           up_es_wr_0,
  input   [15:0]  up_es_wdata_0,
  output  [15:0]  up_es_rdata_0,
  output          up_es_ready_0,
  input           up_es_reset_0,

  output          up_ch_pll_locked_0,
  input           up_ch_rst_0,
  input           up_ch_user_ready_0,
  output          up_ch_rst_done_0,
  input           up_ch_prbsforceerr_0,
  input   [ 3:0]  up_ch_prbssel_0,
  input           up_ch_prbscntreset_0,
  output          up_ch_prbserr_0,
  output          up_ch_prbslocked_0,
  output  [ 1:0]  up_ch_bufstatus_0,
  input           up_ch_bufstatus_rst_0,
  input           up_ch_lpm_dfe_n_0,
  input   [ 2:0]  up_ch_rate_0,
  input   [ 1:0]  up_ch_sys_clk_sel_0,
  input   [ 2:0]  up_ch_out_clk_sel_0,
  input   [ 4:0]  up_ch_tx_diffctrl_0,
  input   [ 4:0]  up_ch_tx_postcursor_0,
  input   [ 4:0]  up_ch_tx_precursor_0,
  input   [ 2:0]  up_ch_loopback_0,
  input           up_ch_enb_0,
  input   [11:0]  up_ch_addr_0,
  input           up_ch_wr_0,
  input   [15:0]  up_ch_wdata_0,
  output  [15:0]  up_ch_rdata_0,
  output          up_ch_ready_0,

  input           up_es_enb_1,
  input   [11:0]  up_es_addr_1,
  input           up_es_wr_1,
  input   [15:0]  up_es_wdata_1,
  output  [15:0]  up_es_rdata_1,
  output          up_es_ready_1,
  input           up_es_reset_1,

  output          up_ch_pll_locked_1,
  input           up_ch_rst_1,
  input           up_ch_user_ready_1,
  output          up_ch_rst_done_1,
  input           up_ch_prbsforceerr_1,
  input   [ 3:0]  up_ch_prbssel_1,
  input           up_ch_prbscntreset_1,
  output          up_ch_prbserr_1,
  output          up_ch_prbslocked_1,
  output  [ 1:0]  up_ch_bufstatus_1,
  input           up_ch_bufstatus_rst_1,
  input           up_ch_lpm_dfe_n_1,
  input   [ 2:0]  up_ch_rate_1,
  input   [ 1:0]  up_ch_sys_clk_sel_1,
  input   [ 2:0]  up_ch_out_clk_sel_1,
  input   [ 4:0]  up_ch_tx_diffctrl_1,
  input   [ 4:0]  up_ch_tx_postcursor_1,
  input   [ 4:0]  up_ch_tx_precursor_1,
  input   [ 2:0]  up_ch_loopback_1,
  input           up_ch_enb_1,
  input   [11:0]  up_ch_addr_1,
  input           up_ch_wr_1,
  input   [15:0]  up_ch_wdata_1,
  output  [15:0]  up_ch_rdata_1,
  output          up_ch_ready_1,

  input           up_es_enb_2,
  input   [11:0]  up_es_addr_2,
  input           up_es_wr_2,
  input   [15:0]  up_es_wdata_2,
  output  [15:0]  up_es_rdata_2,
  output          up_es_ready_2,
  input           up_es_reset_2,

  output          up_ch_pll_locked_2,
  input           up_ch_rst_2,
  input           up_ch_user_ready_2,
  output          up_ch_rst_done_2,
  input           up_ch_prbsforceerr_2,
  input   [ 3:0]  up_ch_prbssel_2,
  input           up_ch_prbscntreset_2,
  output          up_ch_prbserr_2,
  output          up_ch_prbslocked_2,
  output  [ 1:0]  up_ch_bufstatus_2,
  input           up_ch_bufstatus_rst_2,
  input           up_ch_lpm_dfe_n_2,
  input   [ 2:0]  up_ch_rate_2,
  input   [ 1:0]  up_ch_sys_clk_sel_2,
  input   [ 2:0]  up_ch_out_clk_sel_2,
  input   [ 4:0]  up_ch_tx_diffctrl_2,
  input   [ 4:0]  up_ch_tx_postcursor_2,
  input   [ 4:0]  up_ch_tx_precursor_2,
  input   [ 2:0]  up_ch_loopback_2,
  input           up_ch_enb_2,
  input   [11:0]  up_ch_addr_2,
  input           up_ch_wr_2,
  input   [15:0]  up_ch_wdata_2,
  output  [15:0]  up_ch_rdata_2,
  output          up_ch_ready_2,

  input           up_es_enb_3,
  input   [11:0]  up_es_addr_3,
  input           up_es_wr_3,
  input   [15:0]  up_es_wdata_3,
  output  [15:0]  up_es_rdata_3,
  output          up_es_ready_3,
  input           up_es_reset_3,

  output          up_ch_pll_locked_3,
  input           up_ch_rst_3,
  input           up_ch_user_ready_3,
  output          up_ch_rst_done_3,
  input           up_ch_prbsforceerr_3,
  input   [ 3:0]  up_ch_prbssel_3,
  input           up_ch_prbscntreset_3,
  output          up_ch_prbserr_3,
  output          up_ch_prbslocked_3,
  output  [ 1:0]  up_ch_bufstatus_3,
  input           up_ch_bufstatus_rst_3,
  input           up_ch_lpm_dfe_n_3,
  input   [ 2:0]  up_ch_rate_3,
  input   [ 1:0]  up_ch_sys_clk_sel_3,
  input   [ 2:0]  up_ch_out_clk_sel_3,
  input   [ 4:0]  up_ch_tx_diffctrl_3,
  input   [ 4:0]  up_ch_tx_postcursor_3,
  input   [ 4:0]  up_ch_tx_precursor_3,
  input   [ 2:0]  up_ch_loopback_3,
  input           up_ch_enb_3,
  input   [11:0]  up_ch_addr_3,
  input           up_ch_wr_3,
  input   [15:0]  up_ch_wdata_3,
  output  [15:0]  up_ch_rdata_3,
  output          up_ch_ready_3,

  input           up_es_enb_4,
  input   [11:0]  up_es_addr_4,
  input           up_es_wr_4,
  input   [15:0]  up_es_wdata_4,
  output  [15:0]  up_es_rdata_4,
  output          up_es_ready_4,
  input           up_es_reset_4,

  output          up_ch_pll_locked_4,
  input           up_ch_rst_4,
  input           up_ch_user_ready_4,
  output          up_ch_rst_done_4,
  input           up_ch_prbsforceerr_4,
  input   [ 3:0]  up_ch_prbssel_4,
  input           up_ch_prbscntreset_4,
  output          up_ch_prbserr_4,
  output          up_ch_prbslocked_4,
  output  [ 1:0]  up_ch_bufstatus_4,
  input           up_ch_bufstatus_rst_4,
  input           up_ch_lpm_dfe_n_4,
  input   [ 2:0]  up_ch_rate_4,
  input   [ 1:0]  up_ch_sys_clk_sel_4,
  input   [ 2:0]  up_ch_out_clk_sel_4,
  input   [ 4:0]  up_ch_tx_diffctrl_4,
  input   [ 4:0]  up_ch_tx_postcursor_4,
  input   [ 4:0]  up_ch_tx_precursor_4,
  input   [ 2:0]  up_ch_loopback_4,
  input           up_ch_enb_4,
  input   [11:0]  up_ch_addr_4,
  input           up_ch_wr_4,
  input   [15:0]  up_ch_wdata_4,
  output  [15:0]  up_ch_rdata_4,
  output          up_ch_ready_4,

  input           up_es_enb_5,
  input   [11:0]  up_es_addr_5,
  input           up_es_wr_5,
  input   [15:0]  up_es_wdata_5,
  output  [15:0]  up_es_rdata_5,
  output          up_es_ready_5,
  input           up_es_reset_5,

  output          up_ch_pll_locked_5,
  input           up_ch_rst_5,
  input           up_ch_user_ready_5,
  output          up_ch_rst_done_5,
  input           up_ch_prbsforceerr_5,
  input   [ 3:0]  up_ch_prbssel_5,
  input           up_ch_prbscntreset_5,
  output          up_ch_prbserr_5,
  output          up_ch_prbslocked_5,
  output  [ 1:0]  up_ch_bufstatus_5,
  input           up_ch_bufstatus_rst_5,
  input           up_ch_lpm_dfe_n_5,
  input   [ 2:0]  up_ch_rate_5,
  input   [ 1:0]  up_ch_sys_clk_sel_5,
  input   [ 2:0]  up_ch_out_clk_sel_5,
  input   [ 4:0]  up_ch_tx_diffctrl_5,
  input   [ 4:0]  up_ch_tx_postcursor_5,
  input   [ 4:0]  up_ch_tx_precursor_5,
  input   [ 2:0]  up_ch_loopback_5,
  input           up_ch_enb_5,
  input   [11:0]  up_ch_addr_5,
  input           up_ch_wr_5,
  input   [15:0]  up_ch_wdata_5,
  output  [15:0]  up_ch_rdata_5,
  output          up_ch_ready_5,

  input           up_es_enb_6,
  input   [11:0]  up_es_addr_6,
  input           up_es_wr_6,
  input   [15:0]  up_es_wdata_6,
  output  [15:0]  up_es_rdata_6,
  output          up_es_ready_6,
  input           up_es_reset_6,

  output          up_ch_pll_locked_6,
  input           up_ch_rst_6,
  input           up_ch_user_ready_6,
  output          up_ch_rst_done_6,
  input           up_ch_prbsforceerr_6,
  input   [ 3:0]  up_ch_prbssel_6,
  input           up_ch_prbscntreset_6,
  output          up_ch_prbserr_6,
  output          up_ch_prbslocked_6,
  output  [ 1:0]  up_ch_bufstatus_6,
  input           up_ch_bufstatus_rst_6,
  input           up_ch_lpm_dfe_n_6,
  input   [ 2:0]  up_ch_rate_6,
  input   [ 1:0]  up_ch_sys_clk_sel_6,
  input   [ 2:0]  up_ch_out_clk_sel_6,
  input   [ 4:0]  up_ch_tx_diffctrl_6,
  input   [ 4:0]  up_ch_tx_postcursor_6,
  input   [ 4:0]  up_ch_tx_precursor_6,
  input   [ 2:0]  up_ch_loopback_6,
  input           up_ch_enb_6,
  input   [11:0]  up_ch_addr_6,
  input           up_ch_wr_6,
  input   [15:0]  up_ch_wdata_6,
  output  [15:0]  up_ch_rdata_6,
  output          up_ch_ready_6,

  input           up_es_enb_7,
  input   [11:0]  up_es_addr_7,
  input           up_es_wr_7,
  input   [15:0]  up_es_wdata_7,
  output  [15:0]  up_es_rdata_7,
  output          up_es_ready_7,
  input           up_es_reset_7,

  output          up_ch_pll_locked_7,
  input           up_ch_rst_7,
  input           up_ch_user_ready_7,
  output          up_ch_rst_done_7,
  input           up_ch_prbsforceerr_7,
  input   [ 3:0]  up_ch_prbssel_7,
  input           up_ch_prbscntreset_7,
  output          up_ch_prbserr_7,
  output          up_ch_prbslocked_7,
  output  [ 1:0]  up_ch_bufstatus_7,
  input           up_ch_bufstatus_rst_7,
  input           up_ch_lpm_dfe_n_7,
  input   [ 2:0]  up_ch_rate_7,
  input   [ 1:0]  up_ch_sys_clk_sel_7,
  input   [ 2:0]  up_ch_out_clk_sel_7,
  input   [ 4:0]  up_ch_tx_diffctrl_7,
  input   [ 4:0]  up_ch_tx_postcursor_7,
  input   [ 4:0]  up_ch_tx_precursor_7,
  input   [ 2:0]  up_ch_loopback_7,
  input           up_ch_enb_7,
  input   [11:0]  up_ch_addr_7,
  input           up_ch_wr_7,
  input   [15:0]  up_ch_wdata_7,
  output  [15:0]  up_ch_rdata_7,
  output          up_ch_ready_7,

  input           up_es_enb_8,
  input   [11:0]  up_es_addr_8,
  input           up_es_wr_8,
  input   [15:0]  up_es_wdata_8,
  output  [15:0]  up_es_rdata_8,
  output          up_es_ready_8,
  input           up_es_reset_8,

  output          up_ch_pll_locked_8,
  input           up_ch_rst_8,
  input           up_ch_user_ready_8,
  output          up_ch_rst_done_8,
  input           up_ch_prbsforceerr_8,
  input   [ 3:0]  up_ch_prbssel_8,
  input           up_ch_prbscntreset_8,
  output          up_ch_prbserr_8,
  output          up_ch_prbslocked_8,
  output  [ 1:0]  up_ch_bufstatus_8,
  input           up_ch_bufstatus_rst_8,
  input           up_ch_lpm_dfe_n_8,
  input   [ 2:0]  up_ch_rate_8,
  input   [ 1:0]  up_ch_sys_clk_sel_8,
  input   [ 2:0]  up_ch_out_clk_sel_8,
  input   [ 4:0]  up_ch_tx_diffctrl_8,
  input   [ 4:0]  up_ch_tx_postcursor_8,
  input   [ 4:0]  up_ch_tx_precursor_8,
  input   [ 2:0]  up_ch_loopback_8,
  input           up_ch_enb_8,
  input   [11:0]  up_ch_addr_8,
  input           up_ch_wr_8,
  input   [15:0]  up_ch_wdata_8,
  output  [15:0]  up_ch_rdata_8,
  output          up_ch_ready_8,

  input           up_es_enb_9,
  input   [11:0]  up_es_addr_9,
  input           up_es_wr_9,
  input   [15:0]  up_es_wdata_9,
  output  [15:0]  up_es_rdata_9,
  output          up_es_ready_9,
  input           up_es_reset_9,

  output          up_ch_pll_locked_9,
  input           up_ch_rst_9,
  input           up_ch_user_ready_9,
  output          up_ch_rst_done_9,
  input           up_ch_prbsforceerr_9,
  input   [ 3:0]  up_ch_prbssel_9,
  input           up_ch_prbscntreset_9,
  output          up_ch_prbserr_9,
  output          up_ch_prbslocked_9,
  output  [ 1:0]  up_ch_bufstatus_9,
  input           up_ch_bufstatus_rst_9,
  input           up_ch_lpm_dfe_n_9,
  input   [ 2:0]  up_ch_rate_9,
  input   [ 1:0]  up_ch_sys_clk_sel_9,
  input   [ 2:0]  up_ch_out_clk_sel_9,
  input   [ 4:0]  up_ch_tx_diffctrl_9,
  input   [ 4:0]  up_ch_tx_postcursor_9,
  input   [ 4:0]  up_ch_tx_precursor_9,
  input   [ 2:0]  up_ch_loopback_9,
  input           up_ch_enb_9,
  input   [11:0]  up_ch_addr_9,
  input           up_ch_wr_9,
  input   [15:0]  up_ch_wdata_9,
  output  [15:0]  up_ch_rdata_9,
  output          up_ch_ready_9,

  input           up_es_enb_10,
  input   [11:0]  up_es_addr_10,
  input           up_es_wr_10,
  input   [15:0]  up_es_wdata_10,
  output  [15:0]  up_es_rdata_10,
  output          up_es_ready_10,
  input           up_es_reset_10,

  output          up_ch_pll_locked_10,
  input           up_ch_rst_10,
  input           up_ch_user_ready_10,
  output          up_ch_rst_done_10,
  input           up_ch_prbsforceerr_10,
  input   [ 3:0]  up_ch_prbssel_10,
  input           up_ch_prbscntreset_10,
  output          up_ch_prbserr_10,
  output          up_ch_prbslocked_10,
  output  [ 1:0]  up_ch_bufstatus_10,
  input           up_ch_bufstatus_rst_10,
  input           up_ch_lpm_dfe_n_10,
  input   [ 2:0]  up_ch_rate_10,
  input   [ 1:0]  up_ch_sys_clk_sel_10,
  input   [ 2:0]  up_ch_out_clk_sel_10,
  input   [ 4:0]  up_ch_tx_diffctrl_10,
  input   [ 4:0]  up_ch_tx_postcursor_10,
  input   [ 4:0]  up_ch_tx_precursor_10,
  input   [ 2:0]  up_ch_loopback_10,
  input           up_ch_enb_10,
  input   [11:0]  up_ch_addr_10,
  input           up_ch_wr_10,
  input   [15:0]  up_ch_wdata_10,
  output  [15:0]  up_ch_rdata_10,
  output          up_ch_ready_10,

  input           up_es_enb_11,
  input   [11:0]  up_es_addr_11,
  input           up_es_wr_11,
  input   [15:0]  up_es_wdata_11,
  output  [15:0]  up_es_rdata_11,
  output          up_es_ready_11,
  input           up_es_reset_11,

  output          up_ch_pll_locked_11,
  input           up_ch_rst_11,
  input           up_ch_user_ready_11,
  output          up_ch_rst_done_11,
  input           up_ch_prbsforceerr_11,
  input   [ 3:0]  up_ch_prbssel_11,
  input           up_ch_prbscntreset_11,
  output          up_ch_prbserr_11,
  output          up_ch_prbslocked_11,
  output  [ 1:0]  up_ch_bufstatus_11,
  input           up_ch_bufstatus_rst_11,
  input           up_ch_lpm_dfe_n_11,
  input   [ 2:0]  up_ch_rate_11,
  input   [ 1:0]  up_ch_sys_clk_sel_11,
  input   [ 2:0]  up_ch_out_clk_sel_11,
  input   [ 4:0]  up_ch_tx_diffctrl_11,
  input   [ 4:0]  up_ch_tx_postcursor_11,
  input   [ 4:0]  up_ch_tx_precursor_11,
  input   [ 2:0]  up_ch_loopback_11,
  input           up_ch_enb_11,
  input   [11:0]  up_ch_addr_11,
  input           up_ch_wr_11,
  input   [15:0]  up_ch_wdata_11,
  output  [15:0]  up_ch_rdata_11,
  output          up_ch_ready_11,

  input           up_es_enb_12,
  input   [11:0]  up_es_addr_12,
  input           up_es_wr_12,
  input   [15:0]  up_es_wdata_12,
  output  [15:0]  up_es_rdata_12,
  output          up_es_ready_12,
  input           up_es_reset_12,

  output          up_ch_pll_locked_12,
  input           up_ch_rst_12,
  input           up_ch_user_ready_12,
  output          up_ch_rst_done_12,
  input           up_ch_prbsforceerr_12,
  input   [ 3:0]  up_ch_prbssel_12,
  input           up_ch_prbscntreset_12,
  output          up_ch_prbserr_12,
  output          up_ch_prbslocked_12,
  output  [ 1:0]  up_ch_bufstatus_12,
  input           up_ch_bufstatus_rst_12,
  input           up_ch_lpm_dfe_n_12,
  input   [ 2:0]  up_ch_rate_12,
  input   [ 1:0]  up_ch_sys_clk_sel_12,
  input   [ 2:0]  up_ch_out_clk_sel_12,
  input   [ 4:0]  up_ch_tx_diffctrl_12,
  input   [ 4:0]  up_ch_tx_postcursor_12,
  input   [ 4:0]  up_ch_tx_precursor_12,
  input   [ 2:0]  up_ch_loopback_12,
  input           up_ch_enb_12,
  input   [11:0]  up_ch_addr_12,
  input           up_ch_wr_12,
  input   [15:0]  up_ch_wdata_12,
  output  [15:0]  up_ch_rdata_12,
  output          up_ch_ready_12,

  input           up_es_enb_13,
  input   [11:0]  up_es_addr_13,
  input           up_es_wr_13,
  input   [15:0]  up_es_wdata_13,
  output  [15:0]  up_es_rdata_13,
  output          up_es_ready_13,
  input           up_es_reset_13,

  output          up_ch_pll_locked_13,
  input           up_ch_rst_13,
  input           up_ch_user_ready_13,
  output          up_ch_rst_done_13,
  input           up_ch_prbsforceerr_13,
  input   [ 3:0]  up_ch_prbssel_13,
  input           up_ch_prbscntreset_13,
  output          up_ch_prbserr_13,
  output          up_ch_prbslocked_13,
  output  [ 1:0]  up_ch_bufstatus_13,
  input           up_ch_bufstatus_rst_13,
  input           up_ch_lpm_dfe_n_13,
  input   [ 2:0]  up_ch_rate_13,
  input   [ 1:0]  up_ch_sys_clk_sel_13,
  input   [ 2:0]  up_ch_out_clk_sel_13,
  input   [ 4:0]  up_ch_tx_diffctrl_13,
  input   [ 4:0]  up_ch_tx_postcursor_13,
  input   [ 4:0]  up_ch_tx_precursor_13,
  input   [ 2:0]  up_ch_loopback_13,
  input           up_ch_enb_13,
  input   [11:0]  up_ch_addr_13,
  input           up_ch_wr_13,
  input   [15:0]  up_ch_wdata_13,
  output  [15:0]  up_ch_rdata_13,
  output          up_ch_ready_13,

  input           up_es_enb_14,
  input   [11:0]  up_es_addr_14,
  input           up_es_wr_14,
  input   [15:0]  up_es_wdata_14,
  output  [15:0]  up_es_rdata_14,
  output          up_es_ready_14,
  input           up_es_reset_14,

  output          up_ch_pll_locked_14,
  input           up_ch_rst_14,
  input           up_ch_user_ready_14,
  output          up_ch_rst_done_14,
  input           up_ch_prbsforceerr_14,
  input   [ 3:0]  up_ch_prbssel_14,
  input           up_ch_prbscntreset_14,
  output          up_ch_prbserr_14,
  output          up_ch_prbslocked_14,
  output  [ 1:0]  up_ch_bufstatus_14,
  input           up_ch_bufstatus_rst_14,
  input           up_ch_lpm_dfe_n_14,
  input   [ 2:0]  up_ch_rate_14,
  input   [ 1:0]  up_ch_sys_clk_sel_14,
  input   [ 2:0]  up_ch_out_clk_sel_14,
  input   [ 4:0]  up_ch_tx_diffctrl_14,
  input   [ 4:0]  up_ch_tx_postcursor_14,
  input   [ 4:0]  up_ch_tx_precursor_14,
  input   [ 2:0]  up_ch_loopback_14,
  input           up_ch_enb_14,
  input   [11:0]  up_ch_addr_14,
  input           up_ch_wr_14,
  input   [15:0]  up_ch_wdata_14,
  output  [15:0]  up_ch_rdata_14,
  output          up_ch_ready_14,

  input           up_es_enb_15,
  input   [11:0]  up_es_addr_15,
  input           up_es_wr_15,
  input   [15:0]  up_es_wdata_15,
  output  [15:0]  up_es_rdata_15,
  output          up_es_ready_15,
  input           up_es_reset_15,

  output          up_ch_pll_locked_15,
  input           up_ch_rst_15,
  input           up_ch_user_ready_15,
  output          up_ch_rst_done_15,
  input           up_ch_prbsforceerr_15,
  input   [ 3:0]  up_ch_prbssel_15,
  input           up_ch_prbscntreset_15,
  output          up_ch_prbserr_15,
  output          up_ch_prbslocked_15,
  output  [ 1:0]  up_ch_bufstatus_15,
  input           up_ch_bufstatus_rst_15,
  input           up_ch_lpm_dfe_n_15,
  input   [ 2:0]  up_ch_rate_15,
  input   [ 1:0]  up_ch_sys_clk_sel_15,
  input   [ 2:0]  up_ch_out_clk_sel_15,
  input   [ 4:0]  up_ch_tx_diffctrl_15,
  input   [ 4:0]  up_ch_tx_postcursor_15,
  input   [ 4:0]  up_ch_tx_precursor_15,
  input   [ 2:0]  up_ch_loopback_15,
  input           up_ch_enb_15,
  input   [11:0]  up_ch_addr_15,
  input           up_ch_wr_15,
  input   [15:0]  up_ch_wdata_15,
  output  [15:0]  up_ch_rdata_15,
  output          up_ch_ready_15,

  // core side, clocks

  input                             tx_clk,
  input                             rx_clk,
  input                             drp_clk,

  // core side, native DRP

  output                            gt0_drpen,
  output                            gt0_drpwe,
  output  [DRP_ADDR_WIDTH-1:0]      gt0_drpaddr,
  output  [15:0]                    gt0_drpdi,
  input   [15:0]                    gt0_drpdo,
  input                             gt0_drprdy,

  output                            gt1_drpen,
  output                            gt1_drpwe,
  output  [DRP_ADDR_WIDTH-1:0]      gt1_drpaddr,
  output  [15:0]                    gt1_drpdi,
  input   [15:0]                    gt1_drpdo,
  input                             gt1_drprdy,

  output                            gt2_drpen,
  output                            gt2_drpwe,
  output  [DRP_ADDR_WIDTH-1:0]      gt2_drpaddr,
  output  [15:0]                    gt2_drpdi,
  input   [15:0]                    gt2_drpdo,
  input                             gt2_drprdy,

  output                            gt3_drpen,
  output                            gt3_drpwe,
  output  [DRP_ADDR_WIDTH-1:0]      gt3_drpaddr,
  output  [15:0]                    gt3_drpdi,
  input   [15:0]                    gt3_drpdo,
  input                             gt3_drprdy,

  output                            gt4_drpen,
  output                            gt4_drpwe,
  output  [DRP_ADDR_WIDTH-1:0]      gt4_drpaddr,
  output  [15:0]                    gt4_drpdi,
  input   [15:0]                    gt4_drpdo,
  input                             gt4_drprdy,

  output                            gt5_drpen,
  output                            gt5_drpwe,
  output  [DRP_ADDR_WIDTH-1:0]      gt5_drpaddr,
  output  [15:0]                    gt5_drpdi,
  input   [15:0]                    gt5_drpdo,
  input                             gt5_drprdy,

  output                            gt6_drpen,
  output                            gt6_drpwe,
  output  [DRP_ADDR_WIDTH-1:0]      gt6_drpaddr,
  output  [15:0]                    gt6_drpdi,
  input   [15:0]                    gt6_drpdo,
  input                             gt6_drprdy,

  output                            gt7_drpen,
  output                            gt7_drpwe,
  output  [DRP_ADDR_WIDTH-1:0]      gt7_drpaddr,
  output  [15:0]                    gt7_drpdi,
  input   [15:0]                    gt7_drpdo,
  input                             gt7_drprdy,

  output                            gt8_drpen,
  output                            gt8_drpwe,
  output  [DRP_ADDR_WIDTH-1:0]      gt8_drpaddr,
  output  [15:0]                    gt8_drpdi,
  input   [15:0]                    gt8_drpdo,
  input                             gt8_drprdy,

  output                            gt9_drpen,
  output                            gt9_drpwe,
  output  [DRP_ADDR_WIDTH-1:0]      gt9_drpaddr,
  output  [15:0]                    gt9_drpdi,
  input   [15:0]                    gt9_drpdo,
  input                             gt9_drprdy,

  output                            gt10_drpen,
  output                            gt10_drpwe,
  output  [DRP_ADDR_WIDTH-1:0]      gt10_drpaddr,
  output  [15:0]                    gt10_drpdi,
  input   [15:0]                    gt10_drpdo,
  input                             gt10_drprdy,

  output                            gt11_drpen,
  output                            gt11_drpwe,
  output  [DRP_ADDR_WIDTH-1:0]      gt11_drpaddr,
  output  [15:0]                    gt11_drpdi,
  input   [15:0]                    gt11_drpdo,
  input                             gt11_drprdy,

  output                            gt12_drpen,
  output                            gt12_drpwe,
  output  [DRP_ADDR_WIDTH-1:0]      gt12_drpaddr,
  output  [15:0]                    gt12_drpdi,
  input   [15:0]                    gt12_drpdo,
  input                             gt12_drprdy,

  output                            gt13_drpen,
  output                            gt13_drpwe,
  output  [DRP_ADDR_WIDTH-1:0]      gt13_drpaddr,
  output  [15:0]                    gt13_drpdi,
  input   [15:0]                    gt13_drpdo,
  input                             gt13_drprdy,

  output                            gt14_drpen,
  output                            gt14_drpwe,
  output  [DRP_ADDR_WIDTH-1:0]      gt14_drpaddr,
  output  [15:0]                    gt14_drpdi,
  input   [15:0]                    gt14_drpdo,
  input                             gt14_drprdy,

  output                            gt15_drpen,
  output                            gt15_drpwe,
  output  [DRP_ADDR_WIDTH-1:0]      gt15_drpaddr,
  output  [15:0]                    gt15_drpdi,
  input   [15:0]                    gt15_drpdo,
  input                             gt15_drprdy,

  // core side, transceiver control and status

  output  [ 2:0]                    loopback,
  // a PRBS is selected on a lane (up_clk), hold the core reset_pb with it
  output                            prbs_active,
  output  [NUM_OF_LANES*4-1:0]      gt_txprbssel,
  output  [NUM_OF_LANES*4-1:0]      gt_rxprbssel,
  output  [NUM_OF_LANES-1:0]        gt_txprbsforceerr,
  output  [NUM_OF_LANES-1:0]        gt_rxprbscntreset,
  output  [NUM_OF_LANES-1:0]        gt_eyescanreset,
  output  [NUM_OF_LANES-1:0]        gt_rxlpmen,
  output  [NUM_OF_LANES-1:0]        gt_rxdfelpmreset,
  output  [NUM_OF_LANES*5-1:0]      gt_txdiffctrl,
  output  [NUM_OF_LANES*5-1:0]      gt_txpostcursor,
  output  [NUM_OF_LANES*5-1:0]      gt_txprecursor,
  input   [NUM_OF_LANES-1:0]        gt_rxprbserr,
  input   [NUM_OF_LANES-1:0]        gt_rxresetdone,
  input   [NUM_OF_LANES-1:0]        gt_txresetdone,
  input                             gt_pll_lock
);

  // internal signals

  wire    [15:0]        up_es_enb_s;
  wire    [16*12-1:0]   up_es_addr_s;
  wire    [15:0]        up_es_wr_s;
  wire    [16*16-1:0]   up_es_wdata_s;
  wire    [16*16-1:0]   up_es_rdata_s;
  wire    [15:0]        up_es_ready_s;
  wire    [15:0]        up_es_reset_s;
  wire    [15:0]        up_ch_enb_s;
  wire    [16*12-1:0]   up_ch_addr_s;
  wire    [15:0]        up_ch_wr_s;
  wire    [16*16-1:0]   up_ch_wdata_s;
  wire    [16*16-1:0]   up_ch_rdata_s;
  wire    [15:0]        up_ch_ready_s;
  wire    [16*4-1:0]    up_ch_prbssel_s;
  wire    [15:0]        up_ch_prbsforceerr_s;
  wire    [15:0]        up_ch_prbscntreset_s;
  wire    [15:0]        up_ch_lpm_dfe_n_s;
  wire    [16*5-1:0]    up_ch_tx_diffctrl_s;
  wire    [16*5-1:0]    up_ch_tx_postcursor_s;
  wire    [16*5-1:0]    up_ch_tx_precursor_s;
  wire    [16*3-1:0]    up_ch_loopback_s;
  wire    [15:0]        up_ch_prbserr_s;
  wire    [15:0]        up_ch_prbslocked_s;
  wire    [15:0]        up_ch_rst_done_s;
  wire    [15:0]        up_ch_pll_locked_s;
  wire    [15:0]        gt_drpen_s;
  wire    [15:0]        gt_drpwe_s;
  wire    [16*12-1:0]   gt_drpaddr_s;
  wire    [16*16-1:0]   gt_drpdi_s;
  wire    [16*16-1:0]   gt_drpdo_s;
  wire    [15:0]        gt_drprdy_s;

  // lane ports to buses

  assign up_es_enb_s[0] = up_es_enb_0;
  assign up_es_addr_s[0*12 +: 12] = up_es_addr_0;
  assign up_es_wr_s[0] = up_es_wr_0;
  assign up_es_wdata_s[0*16 +: 16] = up_es_wdata_0;
  assign up_es_rdata_0 = up_es_rdata_s[0*16 +: 16];
  assign up_es_ready_0 = up_es_ready_s[0];
  assign up_es_reset_s[0] = up_es_reset_0;
  assign up_ch_enb_s[0] = up_ch_enb_0;
  assign up_ch_addr_s[0*12 +: 12] = up_ch_addr_0;
  assign up_ch_wr_s[0] = up_ch_wr_0;
  assign up_ch_wdata_s[0*16 +: 16] = up_ch_wdata_0;
  assign up_ch_rdata_0 = up_ch_rdata_s[0*16 +: 16];
  assign up_ch_ready_0 = up_ch_ready_s[0];
  assign up_ch_prbssel_s[0*4 +: 4] = up_ch_prbssel_0;
  assign up_ch_prbsforceerr_s[0] = up_ch_prbsforceerr_0;
  assign up_ch_prbscntreset_s[0] = up_ch_prbscntreset_0;
  assign up_ch_lpm_dfe_n_s[0] = up_ch_lpm_dfe_n_0;
  assign up_ch_tx_diffctrl_s[0*5 +: 5] = up_ch_tx_diffctrl_0;
  assign up_ch_tx_postcursor_s[0*5 +: 5] = up_ch_tx_postcursor_0;
  assign up_ch_tx_precursor_s[0*5 +: 5] = up_ch_tx_precursor_0;
  assign up_ch_loopback_s[0*3 +: 3] = up_ch_loopback_0;
  assign up_ch_prbserr_0 = up_ch_prbserr_s[0];
  assign up_ch_prbslocked_0 = up_ch_prbslocked_s[0];
  assign up_ch_rst_done_0 = up_ch_rst_done_s[0];
  assign up_ch_pll_locked_0 = up_ch_pll_locked_s[0];
  assign up_ch_bufstatus_0 = 2'd0;
  assign gt0_drpen = gt_drpen_s[0];
  assign gt0_drpwe = gt_drpwe_s[0];
  assign gt0_drpaddr = gt_drpaddr_s[0*12 +: DRP_ADDR_WIDTH];
  assign gt0_drpdi = gt_drpdi_s[0*16 +: 16];
  assign gt_drpdo_s[0*16 +: 16] = gt0_drpdo;
  assign gt_drprdy_s[0] = gt0_drprdy;

  assign up_es_enb_s[1] = up_es_enb_1;
  assign up_es_addr_s[1*12 +: 12] = up_es_addr_1;
  assign up_es_wr_s[1] = up_es_wr_1;
  assign up_es_wdata_s[1*16 +: 16] = up_es_wdata_1;
  assign up_es_rdata_1 = up_es_rdata_s[1*16 +: 16];
  assign up_es_ready_1 = up_es_ready_s[1];
  assign up_es_reset_s[1] = up_es_reset_1;
  assign up_ch_enb_s[1] = up_ch_enb_1;
  assign up_ch_addr_s[1*12 +: 12] = up_ch_addr_1;
  assign up_ch_wr_s[1] = up_ch_wr_1;
  assign up_ch_wdata_s[1*16 +: 16] = up_ch_wdata_1;
  assign up_ch_rdata_1 = up_ch_rdata_s[1*16 +: 16];
  assign up_ch_ready_1 = up_ch_ready_s[1];
  assign up_ch_prbssel_s[1*4 +: 4] = up_ch_prbssel_1;
  assign up_ch_prbsforceerr_s[1] = up_ch_prbsforceerr_1;
  assign up_ch_prbscntreset_s[1] = up_ch_prbscntreset_1;
  assign up_ch_lpm_dfe_n_s[1] = up_ch_lpm_dfe_n_1;
  assign up_ch_tx_diffctrl_s[1*5 +: 5] = up_ch_tx_diffctrl_1;
  assign up_ch_tx_postcursor_s[1*5 +: 5] = up_ch_tx_postcursor_1;
  assign up_ch_tx_precursor_s[1*5 +: 5] = up_ch_tx_precursor_1;
  assign up_ch_loopback_s[1*3 +: 3] = up_ch_loopback_1;
  assign up_ch_prbserr_1 = up_ch_prbserr_s[1];
  assign up_ch_prbslocked_1 = up_ch_prbslocked_s[1];
  assign up_ch_rst_done_1 = up_ch_rst_done_s[1];
  assign up_ch_pll_locked_1 = up_ch_pll_locked_s[1];
  assign up_ch_bufstatus_1 = 2'd0;
  assign gt1_drpen = gt_drpen_s[1];
  assign gt1_drpwe = gt_drpwe_s[1];
  assign gt1_drpaddr = gt_drpaddr_s[1*12 +: DRP_ADDR_WIDTH];
  assign gt1_drpdi = gt_drpdi_s[1*16 +: 16];
  assign gt_drpdo_s[1*16 +: 16] = gt1_drpdo;
  assign gt_drprdy_s[1] = gt1_drprdy;

  assign up_es_enb_s[2] = up_es_enb_2;
  assign up_es_addr_s[2*12 +: 12] = up_es_addr_2;
  assign up_es_wr_s[2] = up_es_wr_2;
  assign up_es_wdata_s[2*16 +: 16] = up_es_wdata_2;
  assign up_es_rdata_2 = up_es_rdata_s[2*16 +: 16];
  assign up_es_ready_2 = up_es_ready_s[2];
  assign up_es_reset_s[2] = up_es_reset_2;
  assign up_ch_enb_s[2] = up_ch_enb_2;
  assign up_ch_addr_s[2*12 +: 12] = up_ch_addr_2;
  assign up_ch_wr_s[2] = up_ch_wr_2;
  assign up_ch_wdata_s[2*16 +: 16] = up_ch_wdata_2;
  assign up_ch_rdata_2 = up_ch_rdata_s[2*16 +: 16];
  assign up_ch_ready_2 = up_ch_ready_s[2];
  assign up_ch_prbssel_s[2*4 +: 4] = up_ch_prbssel_2;
  assign up_ch_prbsforceerr_s[2] = up_ch_prbsforceerr_2;
  assign up_ch_prbscntreset_s[2] = up_ch_prbscntreset_2;
  assign up_ch_lpm_dfe_n_s[2] = up_ch_lpm_dfe_n_2;
  assign up_ch_tx_diffctrl_s[2*5 +: 5] = up_ch_tx_diffctrl_2;
  assign up_ch_tx_postcursor_s[2*5 +: 5] = up_ch_tx_postcursor_2;
  assign up_ch_tx_precursor_s[2*5 +: 5] = up_ch_tx_precursor_2;
  assign up_ch_loopback_s[2*3 +: 3] = up_ch_loopback_2;
  assign up_ch_prbserr_2 = up_ch_prbserr_s[2];
  assign up_ch_prbslocked_2 = up_ch_prbslocked_s[2];
  assign up_ch_rst_done_2 = up_ch_rst_done_s[2];
  assign up_ch_pll_locked_2 = up_ch_pll_locked_s[2];
  assign up_ch_bufstatus_2 = 2'd0;
  assign gt2_drpen = gt_drpen_s[2];
  assign gt2_drpwe = gt_drpwe_s[2];
  assign gt2_drpaddr = gt_drpaddr_s[2*12 +: DRP_ADDR_WIDTH];
  assign gt2_drpdi = gt_drpdi_s[2*16 +: 16];
  assign gt_drpdo_s[2*16 +: 16] = gt2_drpdo;
  assign gt_drprdy_s[2] = gt2_drprdy;

  assign up_es_enb_s[3] = up_es_enb_3;
  assign up_es_addr_s[3*12 +: 12] = up_es_addr_3;
  assign up_es_wr_s[3] = up_es_wr_3;
  assign up_es_wdata_s[3*16 +: 16] = up_es_wdata_3;
  assign up_es_rdata_3 = up_es_rdata_s[3*16 +: 16];
  assign up_es_ready_3 = up_es_ready_s[3];
  assign up_es_reset_s[3] = up_es_reset_3;
  assign up_ch_enb_s[3] = up_ch_enb_3;
  assign up_ch_addr_s[3*12 +: 12] = up_ch_addr_3;
  assign up_ch_wr_s[3] = up_ch_wr_3;
  assign up_ch_wdata_s[3*16 +: 16] = up_ch_wdata_3;
  assign up_ch_rdata_3 = up_ch_rdata_s[3*16 +: 16];
  assign up_ch_ready_3 = up_ch_ready_s[3];
  assign up_ch_prbssel_s[3*4 +: 4] = up_ch_prbssel_3;
  assign up_ch_prbsforceerr_s[3] = up_ch_prbsforceerr_3;
  assign up_ch_prbscntreset_s[3] = up_ch_prbscntreset_3;
  assign up_ch_lpm_dfe_n_s[3] = up_ch_lpm_dfe_n_3;
  assign up_ch_tx_diffctrl_s[3*5 +: 5] = up_ch_tx_diffctrl_3;
  assign up_ch_tx_postcursor_s[3*5 +: 5] = up_ch_tx_postcursor_3;
  assign up_ch_tx_precursor_s[3*5 +: 5] = up_ch_tx_precursor_3;
  assign up_ch_loopback_s[3*3 +: 3] = up_ch_loopback_3;
  assign up_ch_prbserr_3 = up_ch_prbserr_s[3];
  assign up_ch_prbslocked_3 = up_ch_prbslocked_s[3];
  assign up_ch_rst_done_3 = up_ch_rst_done_s[3];
  assign up_ch_pll_locked_3 = up_ch_pll_locked_s[3];
  assign up_ch_bufstatus_3 = 2'd0;
  assign gt3_drpen = gt_drpen_s[3];
  assign gt3_drpwe = gt_drpwe_s[3];
  assign gt3_drpaddr = gt_drpaddr_s[3*12 +: DRP_ADDR_WIDTH];
  assign gt3_drpdi = gt_drpdi_s[3*16 +: 16];
  assign gt_drpdo_s[3*16 +: 16] = gt3_drpdo;
  assign gt_drprdy_s[3] = gt3_drprdy;

  assign up_es_enb_s[4] = up_es_enb_4;
  assign up_es_addr_s[4*12 +: 12] = up_es_addr_4;
  assign up_es_wr_s[4] = up_es_wr_4;
  assign up_es_wdata_s[4*16 +: 16] = up_es_wdata_4;
  assign up_es_rdata_4 = up_es_rdata_s[4*16 +: 16];
  assign up_es_ready_4 = up_es_ready_s[4];
  assign up_es_reset_s[4] = up_es_reset_4;
  assign up_ch_enb_s[4] = up_ch_enb_4;
  assign up_ch_addr_s[4*12 +: 12] = up_ch_addr_4;
  assign up_ch_wr_s[4] = up_ch_wr_4;
  assign up_ch_wdata_s[4*16 +: 16] = up_ch_wdata_4;
  assign up_ch_rdata_4 = up_ch_rdata_s[4*16 +: 16];
  assign up_ch_ready_4 = up_ch_ready_s[4];
  assign up_ch_prbssel_s[4*4 +: 4] = up_ch_prbssel_4;
  assign up_ch_prbsforceerr_s[4] = up_ch_prbsforceerr_4;
  assign up_ch_prbscntreset_s[4] = up_ch_prbscntreset_4;
  assign up_ch_lpm_dfe_n_s[4] = up_ch_lpm_dfe_n_4;
  assign up_ch_tx_diffctrl_s[4*5 +: 5] = up_ch_tx_diffctrl_4;
  assign up_ch_tx_postcursor_s[4*5 +: 5] = up_ch_tx_postcursor_4;
  assign up_ch_tx_precursor_s[4*5 +: 5] = up_ch_tx_precursor_4;
  assign up_ch_loopback_s[4*3 +: 3] = up_ch_loopback_4;
  assign up_ch_prbserr_4 = up_ch_prbserr_s[4];
  assign up_ch_prbslocked_4 = up_ch_prbslocked_s[4];
  assign up_ch_rst_done_4 = up_ch_rst_done_s[4];
  assign up_ch_pll_locked_4 = up_ch_pll_locked_s[4];
  assign up_ch_bufstatus_4 = 2'd0;
  assign gt4_drpen = gt_drpen_s[4];
  assign gt4_drpwe = gt_drpwe_s[4];
  assign gt4_drpaddr = gt_drpaddr_s[4*12 +: DRP_ADDR_WIDTH];
  assign gt4_drpdi = gt_drpdi_s[4*16 +: 16];
  assign gt_drpdo_s[4*16 +: 16] = gt4_drpdo;
  assign gt_drprdy_s[4] = gt4_drprdy;

  assign up_es_enb_s[5] = up_es_enb_5;
  assign up_es_addr_s[5*12 +: 12] = up_es_addr_5;
  assign up_es_wr_s[5] = up_es_wr_5;
  assign up_es_wdata_s[5*16 +: 16] = up_es_wdata_5;
  assign up_es_rdata_5 = up_es_rdata_s[5*16 +: 16];
  assign up_es_ready_5 = up_es_ready_s[5];
  assign up_es_reset_s[5] = up_es_reset_5;
  assign up_ch_enb_s[5] = up_ch_enb_5;
  assign up_ch_addr_s[5*12 +: 12] = up_ch_addr_5;
  assign up_ch_wr_s[5] = up_ch_wr_5;
  assign up_ch_wdata_s[5*16 +: 16] = up_ch_wdata_5;
  assign up_ch_rdata_5 = up_ch_rdata_s[5*16 +: 16];
  assign up_ch_ready_5 = up_ch_ready_s[5];
  assign up_ch_prbssel_s[5*4 +: 4] = up_ch_prbssel_5;
  assign up_ch_prbsforceerr_s[5] = up_ch_prbsforceerr_5;
  assign up_ch_prbscntreset_s[5] = up_ch_prbscntreset_5;
  assign up_ch_lpm_dfe_n_s[5] = up_ch_lpm_dfe_n_5;
  assign up_ch_tx_diffctrl_s[5*5 +: 5] = up_ch_tx_diffctrl_5;
  assign up_ch_tx_postcursor_s[5*5 +: 5] = up_ch_tx_postcursor_5;
  assign up_ch_tx_precursor_s[5*5 +: 5] = up_ch_tx_precursor_5;
  assign up_ch_loopback_s[5*3 +: 3] = up_ch_loopback_5;
  assign up_ch_prbserr_5 = up_ch_prbserr_s[5];
  assign up_ch_prbslocked_5 = up_ch_prbslocked_s[5];
  assign up_ch_rst_done_5 = up_ch_rst_done_s[5];
  assign up_ch_pll_locked_5 = up_ch_pll_locked_s[5];
  assign up_ch_bufstatus_5 = 2'd0;
  assign gt5_drpen = gt_drpen_s[5];
  assign gt5_drpwe = gt_drpwe_s[5];
  assign gt5_drpaddr = gt_drpaddr_s[5*12 +: DRP_ADDR_WIDTH];
  assign gt5_drpdi = gt_drpdi_s[5*16 +: 16];
  assign gt_drpdo_s[5*16 +: 16] = gt5_drpdo;
  assign gt_drprdy_s[5] = gt5_drprdy;

  assign up_es_enb_s[6] = up_es_enb_6;
  assign up_es_addr_s[6*12 +: 12] = up_es_addr_6;
  assign up_es_wr_s[6] = up_es_wr_6;
  assign up_es_wdata_s[6*16 +: 16] = up_es_wdata_6;
  assign up_es_rdata_6 = up_es_rdata_s[6*16 +: 16];
  assign up_es_ready_6 = up_es_ready_s[6];
  assign up_es_reset_s[6] = up_es_reset_6;
  assign up_ch_enb_s[6] = up_ch_enb_6;
  assign up_ch_addr_s[6*12 +: 12] = up_ch_addr_6;
  assign up_ch_wr_s[6] = up_ch_wr_6;
  assign up_ch_wdata_s[6*16 +: 16] = up_ch_wdata_6;
  assign up_ch_rdata_6 = up_ch_rdata_s[6*16 +: 16];
  assign up_ch_ready_6 = up_ch_ready_s[6];
  assign up_ch_prbssel_s[6*4 +: 4] = up_ch_prbssel_6;
  assign up_ch_prbsforceerr_s[6] = up_ch_prbsforceerr_6;
  assign up_ch_prbscntreset_s[6] = up_ch_prbscntreset_6;
  assign up_ch_lpm_dfe_n_s[6] = up_ch_lpm_dfe_n_6;
  assign up_ch_tx_diffctrl_s[6*5 +: 5] = up_ch_tx_diffctrl_6;
  assign up_ch_tx_postcursor_s[6*5 +: 5] = up_ch_tx_postcursor_6;
  assign up_ch_tx_precursor_s[6*5 +: 5] = up_ch_tx_precursor_6;
  assign up_ch_loopback_s[6*3 +: 3] = up_ch_loopback_6;
  assign up_ch_prbserr_6 = up_ch_prbserr_s[6];
  assign up_ch_prbslocked_6 = up_ch_prbslocked_s[6];
  assign up_ch_rst_done_6 = up_ch_rst_done_s[6];
  assign up_ch_pll_locked_6 = up_ch_pll_locked_s[6];
  assign up_ch_bufstatus_6 = 2'd0;
  assign gt6_drpen = gt_drpen_s[6];
  assign gt6_drpwe = gt_drpwe_s[6];
  assign gt6_drpaddr = gt_drpaddr_s[6*12 +: DRP_ADDR_WIDTH];
  assign gt6_drpdi = gt_drpdi_s[6*16 +: 16];
  assign gt_drpdo_s[6*16 +: 16] = gt6_drpdo;
  assign gt_drprdy_s[6] = gt6_drprdy;

  assign up_es_enb_s[7] = up_es_enb_7;
  assign up_es_addr_s[7*12 +: 12] = up_es_addr_7;
  assign up_es_wr_s[7] = up_es_wr_7;
  assign up_es_wdata_s[7*16 +: 16] = up_es_wdata_7;
  assign up_es_rdata_7 = up_es_rdata_s[7*16 +: 16];
  assign up_es_ready_7 = up_es_ready_s[7];
  assign up_es_reset_s[7] = up_es_reset_7;
  assign up_ch_enb_s[7] = up_ch_enb_7;
  assign up_ch_addr_s[7*12 +: 12] = up_ch_addr_7;
  assign up_ch_wr_s[7] = up_ch_wr_7;
  assign up_ch_wdata_s[7*16 +: 16] = up_ch_wdata_7;
  assign up_ch_rdata_7 = up_ch_rdata_s[7*16 +: 16];
  assign up_ch_ready_7 = up_ch_ready_s[7];
  assign up_ch_prbssel_s[7*4 +: 4] = up_ch_prbssel_7;
  assign up_ch_prbsforceerr_s[7] = up_ch_prbsforceerr_7;
  assign up_ch_prbscntreset_s[7] = up_ch_prbscntreset_7;
  assign up_ch_lpm_dfe_n_s[7] = up_ch_lpm_dfe_n_7;
  assign up_ch_tx_diffctrl_s[7*5 +: 5] = up_ch_tx_diffctrl_7;
  assign up_ch_tx_postcursor_s[7*5 +: 5] = up_ch_tx_postcursor_7;
  assign up_ch_tx_precursor_s[7*5 +: 5] = up_ch_tx_precursor_7;
  assign up_ch_loopback_s[7*3 +: 3] = up_ch_loopback_7;
  assign up_ch_prbserr_7 = up_ch_prbserr_s[7];
  assign up_ch_prbslocked_7 = up_ch_prbslocked_s[7];
  assign up_ch_rst_done_7 = up_ch_rst_done_s[7];
  assign up_ch_pll_locked_7 = up_ch_pll_locked_s[7];
  assign up_ch_bufstatus_7 = 2'd0;
  assign gt7_drpen = gt_drpen_s[7];
  assign gt7_drpwe = gt_drpwe_s[7];
  assign gt7_drpaddr = gt_drpaddr_s[7*12 +: DRP_ADDR_WIDTH];
  assign gt7_drpdi = gt_drpdi_s[7*16 +: 16];
  assign gt_drpdo_s[7*16 +: 16] = gt7_drpdo;
  assign gt_drprdy_s[7] = gt7_drprdy;

  assign up_es_enb_s[8] = up_es_enb_8;
  assign up_es_addr_s[8*12 +: 12] = up_es_addr_8;
  assign up_es_wr_s[8] = up_es_wr_8;
  assign up_es_wdata_s[8*16 +: 16] = up_es_wdata_8;
  assign up_es_rdata_8 = up_es_rdata_s[8*16 +: 16];
  assign up_es_ready_8 = up_es_ready_s[8];
  assign up_es_reset_s[8] = up_es_reset_8;
  assign up_ch_enb_s[8] = up_ch_enb_8;
  assign up_ch_addr_s[8*12 +: 12] = up_ch_addr_8;
  assign up_ch_wr_s[8] = up_ch_wr_8;
  assign up_ch_wdata_s[8*16 +: 16] = up_ch_wdata_8;
  assign up_ch_rdata_8 = up_ch_rdata_s[8*16 +: 16];
  assign up_ch_ready_8 = up_ch_ready_s[8];
  assign up_ch_prbssel_s[8*4 +: 4] = up_ch_prbssel_8;
  assign up_ch_prbsforceerr_s[8] = up_ch_prbsforceerr_8;
  assign up_ch_prbscntreset_s[8] = up_ch_prbscntreset_8;
  assign up_ch_lpm_dfe_n_s[8] = up_ch_lpm_dfe_n_8;
  assign up_ch_tx_diffctrl_s[8*5 +: 5] = up_ch_tx_diffctrl_8;
  assign up_ch_tx_postcursor_s[8*5 +: 5] = up_ch_tx_postcursor_8;
  assign up_ch_tx_precursor_s[8*5 +: 5] = up_ch_tx_precursor_8;
  assign up_ch_loopback_s[8*3 +: 3] = up_ch_loopback_8;
  assign up_ch_prbserr_8 = up_ch_prbserr_s[8];
  assign up_ch_prbslocked_8 = up_ch_prbslocked_s[8];
  assign up_ch_rst_done_8 = up_ch_rst_done_s[8];
  assign up_ch_pll_locked_8 = up_ch_pll_locked_s[8];
  assign up_ch_bufstatus_8 = 2'd0;
  assign gt8_drpen = gt_drpen_s[8];
  assign gt8_drpwe = gt_drpwe_s[8];
  assign gt8_drpaddr = gt_drpaddr_s[8*12 +: DRP_ADDR_WIDTH];
  assign gt8_drpdi = gt_drpdi_s[8*16 +: 16];
  assign gt_drpdo_s[8*16 +: 16] = gt8_drpdo;
  assign gt_drprdy_s[8] = gt8_drprdy;

  assign up_es_enb_s[9] = up_es_enb_9;
  assign up_es_addr_s[9*12 +: 12] = up_es_addr_9;
  assign up_es_wr_s[9] = up_es_wr_9;
  assign up_es_wdata_s[9*16 +: 16] = up_es_wdata_9;
  assign up_es_rdata_9 = up_es_rdata_s[9*16 +: 16];
  assign up_es_ready_9 = up_es_ready_s[9];
  assign up_es_reset_s[9] = up_es_reset_9;
  assign up_ch_enb_s[9] = up_ch_enb_9;
  assign up_ch_addr_s[9*12 +: 12] = up_ch_addr_9;
  assign up_ch_wr_s[9] = up_ch_wr_9;
  assign up_ch_wdata_s[9*16 +: 16] = up_ch_wdata_9;
  assign up_ch_rdata_9 = up_ch_rdata_s[9*16 +: 16];
  assign up_ch_ready_9 = up_ch_ready_s[9];
  assign up_ch_prbssel_s[9*4 +: 4] = up_ch_prbssel_9;
  assign up_ch_prbsforceerr_s[9] = up_ch_prbsforceerr_9;
  assign up_ch_prbscntreset_s[9] = up_ch_prbscntreset_9;
  assign up_ch_lpm_dfe_n_s[9] = up_ch_lpm_dfe_n_9;
  assign up_ch_tx_diffctrl_s[9*5 +: 5] = up_ch_tx_diffctrl_9;
  assign up_ch_tx_postcursor_s[9*5 +: 5] = up_ch_tx_postcursor_9;
  assign up_ch_tx_precursor_s[9*5 +: 5] = up_ch_tx_precursor_9;
  assign up_ch_loopback_s[9*3 +: 3] = up_ch_loopback_9;
  assign up_ch_prbserr_9 = up_ch_prbserr_s[9];
  assign up_ch_prbslocked_9 = up_ch_prbslocked_s[9];
  assign up_ch_rst_done_9 = up_ch_rst_done_s[9];
  assign up_ch_pll_locked_9 = up_ch_pll_locked_s[9];
  assign up_ch_bufstatus_9 = 2'd0;
  assign gt9_drpen = gt_drpen_s[9];
  assign gt9_drpwe = gt_drpwe_s[9];
  assign gt9_drpaddr = gt_drpaddr_s[9*12 +: DRP_ADDR_WIDTH];
  assign gt9_drpdi = gt_drpdi_s[9*16 +: 16];
  assign gt_drpdo_s[9*16 +: 16] = gt9_drpdo;
  assign gt_drprdy_s[9] = gt9_drprdy;

  assign up_es_enb_s[10] = up_es_enb_10;
  assign up_es_addr_s[10*12 +: 12] = up_es_addr_10;
  assign up_es_wr_s[10] = up_es_wr_10;
  assign up_es_wdata_s[10*16 +: 16] = up_es_wdata_10;
  assign up_es_rdata_10 = up_es_rdata_s[10*16 +: 16];
  assign up_es_ready_10 = up_es_ready_s[10];
  assign up_es_reset_s[10] = up_es_reset_10;
  assign up_ch_enb_s[10] = up_ch_enb_10;
  assign up_ch_addr_s[10*12 +: 12] = up_ch_addr_10;
  assign up_ch_wr_s[10] = up_ch_wr_10;
  assign up_ch_wdata_s[10*16 +: 16] = up_ch_wdata_10;
  assign up_ch_rdata_10 = up_ch_rdata_s[10*16 +: 16];
  assign up_ch_ready_10 = up_ch_ready_s[10];
  assign up_ch_prbssel_s[10*4 +: 4] = up_ch_prbssel_10;
  assign up_ch_prbsforceerr_s[10] = up_ch_prbsforceerr_10;
  assign up_ch_prbscntreset_s[10] = up_ch_prbscntreset_10;
  assign up_ch_lpm_dfe_n_s[10] = up_ch_lpm_dfe_n_10;
  assign up_ch_tx_diffctrl_s[10*5 +: 5] = up_ch_tx_diffctrl_10;
  assign up_ch_tx_postcursor_s[10*5 +: 5] = up_ch_tx_postcursor_10;
  assign up_ch_tx_precursor_s[10*5 +: 5] = up_ch_tx_precursor_10;
  assign up_ch_loopback_s[10*3 +: 3] = up_ch_loopback_10;
  assign up_ch_prbserr_10 = up_ch_prbserr_s[10];
  assign up_ch_prbslocked_10 = up_ch_prbslocked_s[10];
  assign up_ch_rst_done_10 = up_ch_rst_done_s[10];
  assign up_ch_pll_locked_10 = up_ch_pll_locked_s[10];
  assign up_ch_bufstatus_10 = 2'd0;
  assign gt10_drpen = gt_drpen_s[10];
  assign gt10_drpwe = gt_drpwe_s[10];
  assign gt10_drpaddr = gt_drpaddr_s[10*12 +: DRP_ADDR_WIDTH];
  assign gt10_drpdi = gt_drpdi_s[10*16 +: 16];
  assign gt_drpdo_s[10*16 +: 16] = gt10_drpdo;
  assign gt_drprdy_s[10] = gt10_drprdy;

  assign up_es_enb_s[11] = up_es_enb_11;
  assign up_es_addr_s[11*12 +: 12] = up_es_addr_11;
  assign up_es_wr_s[11] = up_es_wr_11;
  assign up_es_wdata_s[11*16 +: 16] = up_es_wdata_11;
  assign up_es_rdata_11 = up_es_rdata_s[11*16 +: 16];
  assign up_es_ready_11 = up_es_ready_s[11];
  assign up_es_reset_s[11] = up_es_reset_11;
  assign up_ch_enb_s[11] = up_ch_enb_11;
  assign up_ch_addr_s[11*12 +: 12] = up_ch_addr_11;
  assign up_ch_wr_s[11] = up_ch_wr_11;
  assign up_ch_wdata_s[11*16 +: 16] = up_ch_wdata_11;
  assign up_ch_rdata_11 = up_ch_rdata_s[11*16 +: 16];
  assign up_ch_ready_11 = up_ch_ready_s[11];
  assign up_ch_prbssel_s[11*4 +: 4] = up_ch_prbssel_11;
  assign up_ch_prbsforceerr_s[11] = up_ch_prbsforceerr_11;
  assign up_ch_prbscntreset_s[11] = up_ch_prbscntreset_11;
  assign up_ch_lpm_dfe_n_s[11] = up_ch_lpm_dfe_n_11;
  assign up_ch_tx_diffctrl_s[11*5 +: 5] = up_ch_tx_diffctrl_11;
  assign up_ch_tx_postcursor_s[11*5 +: 5] = up_ch_tx_postcursor_11;
  assign up_ch_tx_precursor_s[11*5 +: 5] = up_ch_tx_precursor_11;
  assign up_ch_loopback_s[11*3 +: 3] = up_ch_loopback_11;
  assign up_ch_prbserr_11 = up_ch_prbserr_s[11];
  assign up_ch_prbslocked_11 = up_ch_prbslocked_s[11];
  assign up_ch_rst_done_11 = up_ch_rst_done_s[11];
  assign up_ch_pll_locked_11 = up_ch_pll_locked_s[11];
  assign up_ch_bufstatus_11 = 2'd0;
  assign gt11_drpen = gt_drpen_s[11];
  assign gt11_drpwe = gt_drpwe_s[11];
  assign gt11_drpaddr = gt_drpaddr_s[11*12 +: DRP_ADDR_WIDTH];
  assign gt11_drpdi = gt_drpdi_s[11*16 +: 16];
  assign gt_drpdo_s[11*16 +: 16] = gt11_drpdo;
  assign gt_drprdy_s[11] = gt11_drprdy;

  assign up_es_enb_s[12] = up_es_enb_12;
  assign up_es_addr_s[12*12 +: 12] = up_es_addr_12;
  assign up_es_wr_s[12] = up_es_wr_12;
  assign up_es_wdata_s[12*16 +: 16] = up_es_wdata_12;
  assign up_es_rdata_12 = up_es_rdata_s[12*16 +: 16];
  assign up_es_ready_12 = up_es_ready_s[12];
  assign up_es_reset_s[12] = up_es_reset_12;
  assign up_ch_enb_s[12] = up_ch_enb_12;
  assign up_ch_addr_s[12*12 +: 12] = up_ch_addr_12;
  assign up_ch_wr_s[12] = up_ch_wr_12;
  assign up_ch_wdata_s[12*16 +: 16] = up_ch_wdata_12;
  assign up_ch_rdata_12 = up_ch_rdata_s[12*16 +: 16];
  assign up_ch_ready_12 = up_ch_ready_s[12];
  assign up_ch_prbssel_s[12*4 +: 4] = up_ch_prbssel_12;
  assign up_ch_prbsforceerr_s[12] = up_ch_prbsforceerr_12;
  assign up_ch_prbscntreset_s[12] = up_ch_prbscntreset_12;
  assign up_ch_lpm_dfe_n_s[12] = up_ch_lpm_dfe_n_12;
  assign up_ch_tx_diffctrl_s[12*5 +: 5] = up_ch_tx_diffctrl_12;
  assign up_ch_tx_postcursor_s[12*5 +: 5] = up_ch_tx_postcursor_12;
  assign up_ch_tx_precursor_s[12*5 +: 5] = up_ch_tx_precursor_12;
  assign up_ch_loopback_s[12*3 +: 3] = up_ch_loopback_12;
  assign up_ch_prbserr_12 = up_ch_prbserr_s[12];
  assign up_ch_prbslocked_12 = up_ch_prbslocked_s[12];
  assign up_ch_rst_done_12 = up_ch_rst_done_s[12];
  assign up_ch_pll_locked_12 = up_ch_pll_locked_s[12];
  assign up_ch_bufstatus_12 = 2'd0;
  assign gt12_drpen = gt_drpen_s[12];
  assign gt12_drpwe = gt_drpwe_s[12];
  assign gt12_drpaddr = gt_drpaddr_s[12*12 +: DRP_ADDR_WIDTH];
  assign gt12_drpdi = gt_drpdi_s[12*16 +: 16];
  assign gt_drpdo_s[12*16 +: 16] = gt12_drpdo;
  assign gt_drprdy_s[12] = gt12_drprdy;

  assign up_es_enb_s[13] = up_es_enb_13;
  assign up_es_addr_s[13*12 +: 12] = up_es_addr_13;
  assign up_es_wr_s[13] = up_es_wr_13;
  assign up_es_wdata_s[13*16 +: 16] = up_es_wdata_13;
  assign up_es_rdata_13 = up_es_rdata_s[13*16 +: 16];
  assign up_es_ready_13 = up_es_ready_s[13];
  assign up_es_reset_s[13] = up_es_reset_13;
  assign up_ch_enb_s[13] = up_ch_enb_13;
  assign up_ch_addr_s[13*12 +: 12] = up_ch_addr_13;
  assign up_ch_wr_s[13] = up_ch_wr_13;
  assign up_ch_wdata_s[13*16 +: 16] = up_ch_wdata_13;
  assign up_ch_rdata_13 = up_ch_rdata_s[13*16 +: 16];
  assign up_ch_ready_13 = up_ch_ready_s[13];
  assign up_ch_prbssel_s[13*4 +: 4] = up_ch_prbssel_13;
  assign up_ch_prbsforceerr_s[13] = up_ch_prbsforceerr_13;
  assign up_ch_prbscntreset_s[13] = up_ch_prbscntreset_13;
  assign up_ch_lpm_dfe_n_s[13] = up_ch_lpm_dfe_n_13;
  assign up_ch_tx_diffctrl_s[13*5 +: 5] = up_ch_tx_diffctrl_13;
  assign up_ch_tx_postcursor_s[13*5 +: 5] = up_ch_tx_postcursor_13;
  assign up_ch_tx_precursor_s[13*5 +: 5] = up_ch_tx_precursor_13;
  assign up_ch_loopback_s[13*3 +: 3] = up_ch_loopback_13;
  assign up_ch_prbserr_13 = up_ch_prbserr_s[13];
  assign up_ch_prbslocked_13 = up_ch_prbslocked_s[13];
  assign up_ch_rst_done_13 = up_ch_rst_done_s[13];
  assign up_ch_pll_locked_13 = up_ch_pll_locked_s[13];
  assign up_ch_bufstatus_13 = 2'd0;
  assign gt13_drpen = gt_drpen_s[13];
  assign gt13_drpwe = gt_drpwe_s[13];
  assign gt13_drpaddr = gt_drpaddr_s[13*12 +: DRP_ADDR_WIDTH];
  assign gt13_drpdi = gt_drpdi_s[13*16 +: 16];
  assign gt_drpdo_s[13*16 +: 16] = gt13_drpdo;
  assign gt_drprdy_s[13] = gt13_drprdy;

  assign up_es_enb_s[14] = up_es_enb_14;
  assign up_es_addr_s[14*12 +: 12] = up_es_addr_14;
  assign up_es_wr_s[14] = up_es_wr_14;
  assign up_es_wdata_s[14*16 +: 16] = up_es_wdata_14;
  assign up_es_rdata_14 = up_es_rdata_s[14*16 +: 16];
  assign up_es_ready_14 = up_es_ready_s[14];
  assign up_es_reset_s[14] = up_es_reset_14;
  assign up_ch_enb_s[14] = up_ch_enb_14;
  assign up_ch_addr_s[14*12 +: 12] = up_ch_addr_14;
  assign up_ch_wr_s[14] = up_ch_wr_14;
  assign up_ch_wdata_s[14*16 +: 16] = up_ch_wdata_14;
  assign up_ch_rdata_14 = up_ch_rdata_s[14*16 +: 16];
  assign up_ch_ready_14 = up_ch_ready_s[14];
  assign up_ch_prbssel_s[14*4 +: 4] = up_ch_prbssel_14;
  assign up_ch_prbsforceerr_s[14] = up_ch_prbsforceerr_14;
  assign up_ch_prbscntreset_s[14] = up_ch_prbscntreset_14;
  assign up_ch_lpm_dfe_n_s[14] = up_ch_lpm_dfe_n_14;
  assign up_ch_tx_diffctrl_s[14*5 +: 5] = up_ch_tx_diffctrl_14;
  assign up_ch_tx_postcursor_s[14*5 +: 5] = up_ch_tx_postcursor_14;
  assign up_ch_tx_precursor_s[14*5 +: 5] = up_ch_tx_precursor_14;
  assign up_ch_loopback_s[14*3 +: 3] = up_ch_loopback_14;
  assign up_ch_prbserr_14 = up_ch_prbserr_s[14];
  assign up_ch_prbslocked_14 = up_ch_prbslocked_s[14];
  assign up_ch_rst_done_14 = up_ch_rst_done_s[14];
  assign up_ch_pll_locked_14 = up_ch_pll_locked_s[14];
  assign up_ch_bufstatus_14 = 2'd0;
  assign gt14_drpen = gt_drpen_s[14];
  assign gt14_drpwe = gt_drpwe_s[14];
  assign gt14_drpaddr = gt_drpaddr_s[14*12 +: DRP_ADDR_WIDTH];
  assign gt14_drpdi = gt_drpdi_s[14*16 +: 16];
  assign gt_drpdo_s[14*16 +: 16] = gt14_drpdo;
  assign gt_drprdy_s[14] = gt14_drprdy;

  assign up_es_enb_s[15] = up_es_enb_15;
  assign up_es_addr_s[15*12 +: 12] = up_es_addr_15;
  assign up_es_wr_s[15] = up_es_wr_15;
  assign up_es_wdata_s[15*16 +: 16] = up_es_wdata_15;
  assign up_es_rdata_15 = up_es_rdata_s[15*16 +: 16];
  assign up_es_ready_15 = up_es_ready_s[15];
  assign up_es_reset_s[15] = up_es_reset_15;
  assign up_ch_enb_s[15] = up_ch_enb_15;
  assign up_ch_addr_s[15*12 +: 12] = up_ch_addr_15;
  assign up_ch_wr_s[15] = up_ch_wr_15;
  assign up_ch_wdata_s[15*16 +: 16] = up_ch_wdata_15;
  assign up_ch_rdata_15 = up_ch_rdata_s[15*16 +: 16];
  assign up_ch_ready_15 = up_ch_ready_s[15];
  assign up_ch_prbssel_s[15*4 +: 4] = up_ch_prbssel_15;
  assign up_ch_prbsforceerr_s[15] = up_ch_prbsforceerr_15;
  assign up_ch_prbscntreset_s[15] = up_ch_prbscntreset_15;
  assign up_ch_lpm_dfe_n_s[15] = up_ch_lpm_dfe_n_15;
  assign up_ch_tx_diffctrl_s[15*5 +: 5] = up_ch_tx_diffctrl_15;
  assign up_ch_tx_postcursor_s[15*5 +: 5] = up_ch_tx_postcursor_15;
  assign up_ch_tx_precursor_s[15*5 +: 5] = up_ch_tx_precursor_15;
  assign up_ch_loopback_s[15*3 +: 3] = up_ch_loopback_15;
  assign up_ch_prbserr_15 = up_ch_prbserr_s[15];
  assign up_ch_prbslocked_15 = up_ch_prbslocked_s[15];
  assign up_ch_rst_done_15 = up_ch_rst_done_s[15];
  assign up_ch_pll_locked_15 = up_ch_pll_locked_s[15];
  assign up_ch_bufstatus_15 = 2'd0;
  assign gt15_drpen = gt_drpen_s[15];
  assign gt15_drpwe = gt_drpwe_s[15];
  assign gt15_drpaddr = gt_drpaddr_s[15*12 +: DRP_ADDR_WIDTH];
  assign gt15_drpdi = gt_drpdi_s[15*16 +: 16];
  assign gt_drpdo_s[15*16 +: 16] = gt15_drpdo;
  assign gt_drprdy_s[15] = gt15_drprdy;

  // common: the core does not expose the QPLL DRP, answer every access

  reg             up_cm_ready_int = 'd0;

  assign up_cm_rdata_0 = 16'd0;
  assign up_cm_ready_0 = up_cm_ready_int;

  always @(negedge up_rstn or posedge up_clk) begin
    if (up_rstn == 1'b0) begin
      up_cm_ready_int <= 1'b0;
    end else begin
      up_cm_ready_int <= up_cm_enb_0;
    end
  end

  // the loopback mode is common to all lanes of the core

  assign loopback = up_ch_loopback_s[2:0];

  // While a PRBS replaces the Aurora data, the core's hot-plug logic sees no
  // clock compensation and resets the RX data path every 2^24 init_clk
  // cycles, which restarts the PRBS checker and clears its error counter.
  // Holding reset_pb keeps the core's link logic, and so the hot-plug
  // counter, in reset; it does not reset the transceivers.

  reg             up_prbs_active = 1'b0;

  assign prbs_active = up_prbs_active;

  always @(negedge up_rstn or posedge up_clk) begin
    if (up_rstn == 1'b0) begin
      up_prbs_active <= 1'b0;
    end else begin
      up_prbs_active <= |up_ch_prbssel_s[NUM_OF_LANES*4-1:0];
    end
  end

  // lanes

  genvar n;
  generate
  for (n = 0; n < 16; n = n + 1) begin: g_lane
  if (n < NUM_OF_LANES) begin: g_used

  util_adxcvr_aurora_lane #(
    .DRP_CLK_ASYNC (DRP_CLK_ASYNC)
  ) i_lane (
    .up_rstn (up_rstn),
    .up_clk (up_clk),
    .up_es_enb (up_es_enb_s[n]),
    .up_es_addr (up_es_addr_s[n*12 +: 12]),
    .up_es_wr (up_es_wr_s[n]),
    .up_es_wdata (up_es_wdata_s[n*16 +: 16]),
    .up_es_rdata (up_es_rdata_s[n*16 +: 16]),
    .up_es_ready (up_es_ready_s[n]),
    .up_es_reset (up_es_reset_s[n]),
    .up_ch_enb (up_ch_enb_s[n]),
    .up_ch_addr (up_ch_addr_s[n*12 +: 12]),
    .up_ch_wr (up_ch_wr_s[n]),
    .up_ch_wdata (up_ch_wdata_s[n*16 +: 16]),
    .up_ch_rdata (up_ch_rdata_s[n*16 +: 16]),
    .up_ch_ready (up_ch_ready_s[n]),
    .up_ch_prbssel (up_ch_prbssel_s[n*4 +: 4]),
    .up_ch_prbsforceerr (up_ch_prbsforceerr_s[n]),
    .up_ch_prbscntreset (up_ch_prbscntreset_s[n]),
    .up_ch_prbserr (up_ch_prbserr_s[n]),
    .up_ch_prbslocked (up_ch_prbslocked_s[n]),
    .up_ch_rst_done (up_ch_rst_done_s[n]),
    .up_ch_pll_locked (up_ch_pll_locked_s[n]),
    .tx_clk (tx_clk),
    .rx_clk (rx_clk),
    .drp_clk (drp_clk),
    .gt_drpen (gt_drpen_s[n]),
    .gt_drpwe (gt_drpwe_s[n]),
    .gt_drpaddr (gt_drpaddr_s[n*12 +: 12]),
    .gt_drpdi (gt_drpdi_s[n*16 +: 16]),
    .gt_drpdo (gt_drpdo_s[n*16 +: 16]),
    .gt_drprdy (gt_drprdy_s[n]),
    .gt_txprbssel (gt_txprbssel[n*4 +: 4]),
    .gt_rxprbssel (gt_rxprbssel[n*4 +: 4]),
    .gt_txprbsforceerr (gt_txprbsforceerr[n]),
    .gt_rxprbscntreset (gt_rxprbscntreset[n]),
    .up_ch_lpm_dfe_n (up_ch_lpm_dfe_n_s[n]),
    .gt_rxdfelpmreset (gt_rxdfelpmreset[n]),
    .gt_rxprbserr (gt_rxprbserr[n]),
    .gt_rxresetdone (gt_rxresetdone[n]),
    .gt_txresetdone (gt_txresetdone[n]),
    .gt_pll_lock (gt_pll_lock));

  assign gt_eyescanreset[n] = up_es_reset_s[n];
  assign gt_rxlpmen[n] = up_ch_lpm_dfe_n_s[n];
  assign gt_txdiffctrl[n*5 +: 5] = up_ch_tx_diffctrl_s[n*5 +: 5];
  assign gt_txpostcursor[n*5 +: 5] = up_ch_tx_postcursor_s[n*5 +: 5];
  assign gt_txprecursor[n*5 +: 5] = up_ch_tx_precursor_s[n*5 +: 5];

  end else begin: g_unused

  assign up_es_rdata_s[n*16 +: 16] = 16'd0;
  assign up_es_ready_s[n] = 1'b0;
  assign up_ch_rdata_s[n*16 +: 16] = 16'd0;
  assign up_ch_ready_s[n] = 1'b0;
  assign up_ch_prbserr_s[n] = 1'b0;
  assign up_ch_prbslocked_s[n] = 1'b0;
  assign up_ch_rst_done_s[n] = 1'b0;
  assign up_ch_pll_locked_s[n] = 1'b0;
  assign gt_drpen_s[n] = 1'b0;
  assign gt_drpwe_s[n] = 1'b0;
  assign gt_drpaddr_s[n*12 +: 12] = 12'd0;
  assign gt_drpdi_s[n*16 +: 16] = 16'd0;

  end
  end
  endgenerate

endmodule
