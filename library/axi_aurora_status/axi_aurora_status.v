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

// Status, error counters and reset control of an Aurora 64B66B core.
//
// The core status and the error events are in the core user_clk domain. The
// event counters run free in user_clk and cross to up_clk in Gray code; the
// "clear counters" action stores the current values as a baseline in up_clk,
// so it works without a running user_clk and never makes a counter jump.

`timescale 1ns/100ps

module axi_aurora_status #(

  parameter   ID = 0,
  parameter   NUM_OF_LANES = 1,
  parameter   PAYLOAD_CHECKER = 1,
  // 1: drive the GT PRBS controls of a core without axi_adxcvr (gt_prbs_*)
  parameter   GT_PRBS_CTRL = 0,
  // up_clk cycles without a user_clk heartbeat before user_clk is reported dead
  parameter   WATCHDOG_BITS = 12,
  // 1: pulse pma_init when gt_pll_lock stays low, and when the GT PRBS
  // select returns to 0 (GT_PRBS_CTRL = 1), see GT reset recovery
  parameter   GT_RECOVERY = 0,
  // up_clk cycles (log2) gt_pll_lock must stay low before a recovery
  parameter   GT_RECOVERY_WAIT_BITS = 24,
  // up_clk cycles (log2) the recovery holds pma_init
  parameter   GT_RECOVERY_PULSE_BITS = 16
) (

  // aurora core (user_clk domain)

  input                         user_clk,
  input                         channel_up,
  input   [NUM_OF_LANES-1:0]    lane_up,
  input                         soft_err,
  input                         hard_err,
  input                         gt_pll_lock,
  input                         mmcm_not_locked,
  input   [NUM_OF_LANES-1:0]    rx_reset_done,
  input   [NUM_OF_LANES-1:0]    tx_reset_done,

  // payload generator and checker (user_clk domain)

  input                         payload_err,
  input                         payload_valid,
  input                         payload_locked,
  output                        payload_enable,
  output                        payload_inject_err,

  // GT PRBS controls (GT_PRBS_CTRL = 1), in the gt_prbs_clk domain

  input                         gt_prbs_clk,
  output  [ 3:0]                gt_prbs_sel,
  output                        gt_prbs_cnt_reset,
  output                        gt_prbs_force_err,

  // core resets: pma_init in the core init_clk domain, reset_pb in user_clk

  input                         init_clk,
  output                        pma_init,
  output                        reset_pb,

  // axi interface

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

  // version 1.00.a

  localparam  [31:0]  VERSION = 32'h00010061;
  localparam  [31:0]  MAGIC = 32'h41555241;

  // internal registers

  reg                 up_wack = 'd0;
  reg                 up_rack = 'd0;
  reg     [31:0]      up_rdata = 'd0;
  reg     [31:0]      up_scratch = 'd0;
  reg                 up_pma_init = 'd0;
  reg                 up_reset_pb = 'd0;
  reg                 up_payload_enable = 'd1;
  reg                 up_clear = 'd0;
  reg                 up_inject = 'd0;
  reg     [ 3:0]      up_gt_prbs_sel = 'd0;
  reg                 up_gt_prbs_cnt_reset = 'd0;
  reg                 up_gt_prbs_force_err = 'd0;
  reg     [31:0]      up_soft_base = 'd0;
  reg     [31:0]      up_hard_base = 'd0;
  reg     [31:0]      up_payload_err_base = 'd0;
  reg     [63:0]      up_payload_words_base = 'd0;
  reg     [31:0]      up_payload_words_hi = 'd0;
  reg     [31:0]      up_link_drops = 'd0;
  reg                 up_link_up_d = 'd0;
  reg                 up_heartbeat_d = 'd0;
  reg [WATCHDOG_BITS-1:0] up_heartbeat_age = {WATCHDOG_BITS{1'b1}};
  reg                 up_pma_init_hold = 1'b1;
  reg                 up_reset_pb_hold = 1'b1;
  reg                 up_gt_recovery_dis = 'd0;
  reg     [GT_RECOVERY_WAIT_BITS:0] up_gt_recovery_wait = 'd0;
  reg     [GT_RECOVERY_PULSE_BITS:0] up_gt_recovery_pulse = 'd0;
  reg     [31:0]      up_gt_recoveries = 'd0;
  reg                 up_gt_prbs_on_d = 'd0;

  reg     [31:0]      user_soft_count = 'd0;
  reg     [31:0]      user_hard_count = 'd0;
  reg     [31:0]      user_payload_err_count = 'd0;
  reg     [63:0]      user_payload_words = 'd0;
  reg                 user_hard_err_d = 'd0;
  reg     [ 7:0]      user_heartbeat = 'd0;
  reg     [ 1:0]      user_reset_pb = 2'b11;

  // internal signals

  wire                up_clk;
  wire                up_rstn;
  wire                up_wreq_s;
  wire    [ 9:0]      up_waddr_s;
  wire    [31:0]      up_wdata_s;
  wire                up_rreq_s;
  wire                up_gt_prbs_on_s;
  wire                up_gt_prbs_exit_s;
  wire                up_gt_recovery_start_s;
  wire    [ 9:0]      up_raddr_s;
  wire    [ 7:0]      up_status_s;
  wire                up_heartbeat_s;
  wire                up_alive_s;
  wire                up_link_up_s;
  wire    [NUM_OF_LANES-1:0] up_lane_up_s;
  wire    [31:0]      up_soft_count_s;
  wire    [31:0]      up_hard_count_s;
  wire    [31:0]      up_payload_err_count_s;
  wire    [63:0]      up_payload_words_s;
  wire    [31:0]      up_soft_err_s;
  wire    [31:0]      up_hard_err_s;
  wire    [31:0]      up_payload_errors_s;
  wire    [63:0]      up_payload_words_cnt_s;
  wire    [15:0]      up_lane_up_mask_s;
  wire                user_payload_enable_s;
  wire                user_inject_s;

  assign up_clk = s_axi_aclk;
  assign up_rstn = s_axi_aresetn;

  // user_clk counters (free running)

  always @(posedge user_clk) begin
    user_heartbeat <= user_heartbeat + 1'b1;
    user_hard_err_d <= hard_err;
    if (soft_err == 1'b1) begin
      user_soft_count <= user_soft_count + 1'b1;
    end
    if ((hard_err == 1'b1) && (user_hard_err_d == 1'b0)) begin
      user_hard_count <= user_hard_count + 1'b1;
    end
    if ((payload_err == 1'b1) && (PAYLOAD_CHECKER != 0)) begin
      user_payload_err_count <= user_payload_err_count + 1'b1;
    end
    if ((payload_valid == 1'b1) && (PAYLOAD_CHECKER != 0)) begin
      user_payload_words <= user_payload_words + 1'b1;
    end
  end

  sync_gray #(
    .DATA_WIDTH (32)
  ) i_sync_gray_soft (
    .in_clk (user_clk),
    .in_resetn (1'b1),
    .in_count (user_soft_count),
    .out_resetn (1'b1),
    .out_clk (up_clk),
    .out_count (up_soft_count_s));

  sync_gray #(
    .DATA_WIDTH (32)
  ) i_sync_gray_hard (
    .in_clk (user_clk),
    .in_resetn (1'b1),
    .in_count (user_hard_count),
    .out_resetn (1'b1),
    .out_clk (up_clk),
    .out_count (up_hard_count_s));

  sync_gray #(
    .DATA_WIDTH (32)
  ) i_sync_gray_payload_err (
    .in_clk (user_clk),
    .in_resetn (1'b1),
    .in_count (user_payload_err_count),
    .out_resetn (1'b1),
    .out_clk (up_clk),
    .out_count (up_payload_err_count_s));

  sync_gray #(
    .DATA_WIDTH (64)
  ) i_sync_gray_payload_words (
    .in_clk (user_clk),
    .in_resetn (1'b1),
    .in_count (user_payload_words),
    .out_resetn (1'b1),
    .out_clk (up_clk),
    .out_count (up_payload_words_s));

  // status levels (no coherency between the bits is needed)

  sync_bits #(
    .NUM_OF_BITS (8 + NUM_OF_LANES)
  ) i_sync_bits_status (
    .in_bits ({lane_up, user_heartbeat[7], payload_locked, &tx_reset_done,
      &rx_reset_done, hard_err, ~mmcm_not_locked, gt_pll_lock, channel_up}),
    .out_resetn (1'b1),
    .out_clk (up_clk),
    .out_bits ({up_lane_up_s, up_heartbeat_s, up_status_s[7], up_status_s[5:0]}));

  // user_clk heartbeat; a stopped user_clk freezes the synchronized levels

  assign up_alive_s = ~(&up_heartbeat_age);
  assign up_status_s[6] = up_alive_s;
  assign up_link_up_s = up_status_s[0] & up_alive_s;

  always @(posedge up_clk) begin
    up_heartbeat_d <= up_heartbeat_s;
    if (up_heartbeat_d != up_heartbeat_s) begin
      up_heartbeat_age <= 'd0;
    end else if (up_alive_s == 1'b1) begin
      up_heartbeat_age <= up_heartbeat_age + 1'b1;
    end
  end

  // counter values relative to the last clear

  assign up_soft_err_s = up_soft_count_s - up_soft_base;
  assign up_hard_err_s = up_hard_count_s - up_hard_base;
  assign up_payload_errors_s = up_payload_err_count_s - up_payload_err_base;
  assign up_payload_words_cnt_s = up_payload_words_s - up_payload_words_base;
  assign up_lane_up_mask_s = up_lane_up_s & {NUM_OF_LANES{up_alive_s}};

  // processor write interface

  always @(negedge up_rstn or posedge up_clk) begin
    if (up_rstn == 1'b0) begin
      up_wack <= 'd0;
      up_scratch <= 'd0;
      up_pma_init <= 'd0;
      up_reset_pb <= 'd0;
      up_payload_enable <= 'd1;
      up_clear <= 'd0;
      up_inject <= 'd0;
      up_gt_prbs_sel <= 'd0;
      up_gt_prbs_cnt_reset <= 'd0;
      up_gt_prbs_force_err <= 'd0;
      up_gt_recovery_dis <= 'd0;
    end else begin
      up_wack <= up_wreq_s;
      up_clear <= 'd0;
      up_inject <= 'd0;
      up_gt_prbs_cnt_reset <= 'd0;
      up_gt_prbs_force_err <= 'd0;
      if ((up_wreq_s == 1'b1) && (up_waddr_s == 10'h002)) begin
        up_scratch <= up_wdata_s;
      end
      if ((up_wreq_s == 1'b1) && (up_waddr_s == 10'h020)) begin
        up_pma_init <= up_wdata_s[0];
        up_reset_pb <= up_wdata_s[1];
        up_payload_enable <= up_wdata_s[4];
        if (GT_RECOVERY != 0) begin
          up_gt_recovery_dis <= up_wdata_s[8];
        end
        if (GT_PRBS_CTRL != 0) begin
          up_gt_prbs_sel <= up_wdata_s[15:12];
        end
      end
      if ((up_wreq_s == 1'b1) && (up_waddr_s == 10'h021)) begin
        up_clear <= up_wdata_s[0];
        up_inject <= up_wdata_s[1];
        if (GT_PRBS_CTRL != 0) begin
          up_gt_prbs_cnt_reset <= up_wdata_s[2];
          up_gt_prbs_force_err <= up_wdata_s[3];
        end
      end
    end
  end

  // clear counters, link drops

  always @(negedge up_rstn or posedge up_clk) begin
    if (up_rstn == 1'b0) begin
      up_soft_base <= 'd0;
      up_hard_base <= 'd0;
      up_payload_err_base <= 'd0;
      up_payload_words_base <= 'd0;
      up_link_drops <= 'd0;
      up_link_up_d <= 'd0;
    end else begin
      up_link_up_d <= up_link_up_s;
      if (up_clear == 1'b1) begin
        up_soft_base <= up_soft_count_s;
        up_hard_base <= up_hard_count_s;
        up_payload_err_base <= up_payload_err_count_s;
        up_payload_words_base <= up_payload_words_s;
        up_link_drops <= 'd0;
      end else if ((up_link_up_d == 1'b1) && (up_link_up_s == 1'b0)) begin
        up_link_drops <= up_link_drops + 1'b1;
      end
    end
  end

  // processor read interface

  always @(negedge up_rstn or posedge up_clk) begin
    if (up_rstn == 1'b0) begin
      up_rack <= 'd0;
      up_rdata <= 'd0;
      up_payload_words_hi <= 'd0;
    end else begin
      up_rack <= up_rreq_s;
      if (up_rreq_s == 1'b1) begin
        case (up_raddr_s)
          10'h000: up_rdata <= VERSION;
          10'h001: up_rdata <= ID;
          10'h002: up_rdata <= up_scratch;
          10'h003: up_rdata <= MAGIC;
          10'h004: up_rdata <= {21'd0, (GT_RECOVERY != 0) ? 1'b1 : 1'b0,
                                (GT_PRBS_CTRL != 0) ? 1'b1 : 1'b0,
                                (PAYLOAD_CHECKER != 0) ? 1'b1 : 1'b0,
                                NUM_OF_LANES[7:0]};
          10'h010: up_rdata <= {24'd0, up_status_s[7] & up_alive_s,
                                up_status_s[6:1], up_link_up_s};
          10'h011: up_rdata <= {16'd0, up_lane_up_mask_s};
          10'h012: up_rdata <= up_soft_err_s;
          10'h013: up_rdata <= up_hard_err_s;
          10'h014: up_rdata <= up_link_drops;
          10'h015: up_rdata <= up_payload_errors_s;
          10'h016: up_rdata <= up_payload_words_cnt_s[31:0];
          10'h017: up_rdata <= up_payload_words_hi;
          10'h018: up_rdata <= up_gt_recoveries;
          10'h020: up_rdata <= {16'd0, up_gt_prbs_sel, 3'd0, up_gt_recovery_dis,
                                3'd0, up_payload_enable, 2'd0, up_reset_pb,
                                up_pma_init};
          default: up_rdata <= 'd0;
        endcase
        if (up_raddr_s == 10'h016) begin
          up_payload_words_hi <= up_payload_words_cnt_s[63:32];
        end
      end
    end
  end

  // GT reset recovery. On UltraScale GTs the transceiver reset helper of
  // the Aurora core latches its TX/RX reset done low if the PLL loses lock
  // after the reset sequence (a reference clock disturbance), and
  // gt_pll_lock stays low until pma_init. If gt_pll_lock stays low for
  // 2^GT_RECOVERY_WAIT_BITS up_clk cycles (longer than a reset sequence),
  // assert reset_pb for 2^GT_RECOVERY_PULSE_BITS up_clk cycles and pma_init
  // for the first half, so reset_pb is released after pma_init. Retried at
  // that interval while the lock does not come back.
  //
  // With GT_PRBS_CTRL, the same pulse follows a GT PRBS select change to 0:
  // the GT PRBS generator and checker replace the Aurora data, and the link
  // does not come back without a transceiver reset.
  //
  // Neither while software holds pma_init, nor when disabled (CONTROL[8]).

  assign up_gt_prbs_on_s = (GT_PRBS_CTRL != 0) ? |up_gt_prbs_sel : 1'b0;
  assign up_gt_prbs_exit_s = up_gt_prbs_on_d & ~up_gt_prbs_on_s;
  assign up_gt_recovery_start_s = (GT_RECOVERY != 0) &&
    (up_gt_recovery_dis == 1'b0) && (up_pma_init == 1'b0) &&
    (up_gt_recovery_pulse[GT_RECOVERY_PULSE_BITS] == 1'b0) &&
    ((up_gt_recovery_wait[GT_RECOVERY_WAIT_BITS] == 1'b1) ||
    (up_gt_prbs_exit_s == 1'b1));

  always @(negedge up_rstn or posedge up_clk) begin
    if (up_rstn == 1'b0) begin
      up_gt_recovery_wait <= 'd0;
      up_gt_recovery_pulse <= 'd0;
      up_gt_recoveries <= 'd0;
      up_gt_prbs_on_d <= 'd0;
    end else begin
      up_gt_prbs_on_d <= up_gt_prbs_on_s;
      if ((GT_RECOVERY == 0) || (up_gt_recovery_dis == 1'b1) ||
        (up_pma_init == 1'b1) || (up_status_s[1] == 1'b1) ||
        (up_gt_recovery_pulse[GT_RECOVERY_PULSE_BITS] == 1'b1)) begin
        up_gt_recovery_wait <= 'd0;
      end else begin
        up_gt_recovery_wait <= up_gt_recovery_wait + 1'b1;
      end
      if (up_gt_recovery_pulse[GT_RECOVERY_PULSE_BITS] == 1'b1) begin
        up_gt_recovery_pulse <= up_gt_recovery_pulse + 1'b1;
      end else if (up_gt_recovery_start_s == 1'b1) begin
        up_gt_recovery_pulse <= {1'b1, {GT_RECOVERY_PULSE_BITS{1'b0}}};
      end
      if (up_clear == 1'b1) begin
        up_gt_recoveries <= 'd0;
      end else if (up_gt_recovery_start_s == 1'b1) begin
        up_gt_recoveries <= up_gt_recoveries + 1'b1;
      end
    end
  end

  // core resets, held while the interface is in reset; reset_pb is held
  // while pma_init is asserted (pma_init needs reset_pb around it) and
  // while a GT PRBS pattern is selected (no Aurora link resets then)

  always @(negedge up_rstn or posedge up_clk) begin
    if (up_rstn == 1'b0) begin
      up_pma_init_hold <= 1'b1;
      up_reset_pb_hold <= 1'b1;
    end else begin
      up_pma_init_hold <= up_pma_init |
        (up_gt_recovery_pulse[GT_RECOVERY_PULSE_BITS] &
        ~up_gt_recovery_pulse[GT_RECOVERY_PULSE_BITS-1]);
      up_reset_pb_hold <= up_reset_pb | up_pma_init |
        up_gt_recovery_pulse[GT_RECOVERY_PULSE_BITS] | up_gt_prbs_on_s;
    end
  end

  sync_bits #(
    .NUM_OF_BITS (1)
  ) i_sync_bits_pma_init (
    .in_bits (up_pma_init_hold),
    .out_resetn (1'b1),
    .out_clk (init_clk),
    .out_bits (pma_init));

  // asynchronous assertion, synchronous release in user_clk

  always @(posedge user_clk or posedge up_reset_pb_hold) begin
    if (up_reset_pb_hold == 1'b1) begin
      user_reset_pb <= 2'b11;
    end else begin
      user_reset_pb <= {user_reset_pb[0], 1'b0};
    end
  end

  assign reset_pb = user_reset_pb[1];

  // payload generator controls

  sync_bits #(
    .NUM_OF_BITS (1)
  ) i_sync_bits_payload_enable (
    .in_bits (up_payload_enable),
    .out_resetn (1'b1),
    .out_clk (user_clk),
    .out_bits (user_payload_enable_s));

  sync_event #(
    .NUM_OF_EVENTS (1)
  ) i_sync_event_inject (
    .in_clk (up_clk),
    .in_event (up_inject),
    .out_clk (user_clk),
    .out_event (user_inject_s));

  assign payload_enable = user_payload_enable_s;
  assign payload_inject_err = user_inject_s;

  // GT PRBS controls

  generate
  if (GT_PRBS_CTRL != 0) begin: g_gt_prbs

  sync_bits #(
    .NUM_OF_BITS (4)
  ) i_sync_bits_gt_prbs_sel (
    .in_bits (up_gt_prbs_sel),
    .out_resetn (1'b1),
    .out_clk (gt_prbs_clk),
    .out_bits (gt_prbs_sel));

  reg     [ 3:0]  gt_prbs_cnt_reset_cnt = 4'd0;

  wire            gt_prbs_cnt_reset_s;

  sync_event #(
    .NUM_OF_EVENTS (2)
  ) i_sync_event_gt_prbs (
    .in_clk (up_clk),
    .in_event ({up_gt_prbs_force_err, up_gt_prbs_cnt_reset}),
    .out_clk (gt_prbs_clk),
    .out_event ({gt_prbs_force_err, gt_prbs_cnt_reset_s}));

  // the transceiver may sample the counter reset in another clock domain,
  // hold it for 8 gt_prbs_clk cycles

  always @(posedge gt_prbs_clk) begin
    if (gt_prbs_cnt_reset_s == 1'b1) begin
      gt_prbs_cnt_reset_cnt <= 4'h8;
    end else if (gt_prbs_cnt_reset_cnt[3] == 1'b1) begin
      gt_prbs_cnt_reset_cnt <= gt_prbs_cnt_reset_cnt + 1'b1;
    end
  end

  assign gt_prbs_cnt_reset = gt_prbs_cnt_reset_cnt[3];

  end else begin: g_no_gt_prbs

  assign gt_prbs_sel = 4'd0;
  assign gt_prbs_cnt_reset = 1'b0;
  assign gt_prbs_force_err = 1'b0;

  end
  endgenerate

  // axi interface

  up_axi #(
    .AXI_ADDRESS_WIDTH (12)
  ) i_up_axi (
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
    .up_wreq (up_wreq_s),
    .up_waddr (up_waddr_s),
    .up_wdata (up_wdata_s),
    .up_wack (up_wack),
    .up_rreq (up_rreq_s),
    .up_raddr (up_raddr_s),
    .up_rdata (up_rdata),
    .up_rack (up_rack));

endmodule
