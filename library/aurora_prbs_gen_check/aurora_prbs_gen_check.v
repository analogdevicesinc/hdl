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

// PRBS-31 payload generator and checker for the Aurora 64B66B user
// interface. Each 64-bit lane word carries the next 64 bits of an
// independent PRBS-31 (x^31 + x^28 + 1) sequence, first bit in bit 63.
//
// The checker seeds itself from the received data: it locks after
// LOCK_WORDS consecutive words that continue the sequence of the previous
// word, then checks every word against its own sequence, so a single bit
// error is one word error. It loses lock after LOSS_WORDS consecutive word
// errors (e.g. the far end restarted) and resynchronizes.
//
// The Aurora user data ports are [0:64*N-1]; connect them to the [64*N-1:0]
// ports here directly. Both directions map bit for bit, so the sequence on
// the line is the same as between two instances of this module.

`timescale 1ns/100ps

module aurora_prbs_gen_check #(

  parameter   NUM_OF_LANES = 1,
  parameter   LOCK_WORDS = 8,
  parameter   LOSS_WORDS = 16
) (

  input                             clk,
  input                             rst,

  input                             enable,
  input                             inject_err,

  // generator (to the core s_axi_tx)

  output  [NUM_OF_LANES*64-1:0]     m_axis_tdata,
  output                            m_axis_tvalid,
  input                             m_axis_tready,

  // checker (from the core m_axi_rx)

  input   [NUM_OF_LANES*64-1:0]     s_axis_tdata,
  input                             s_axis_tvalid,

  // status

  output  reg                       err_pulse = 1'b0,
  output  reg                       word_valid = 1'b0,
  output                            locked
);

  // next 64 bits and state of a PRBS-31 sequence

  function [94:0] prbs31_64;
    input [30:0] state;
    reg   [30:0] s;
    reg   [63:0] d;
    integer i;
    begin
      s = state;
      for (i = 63; i >= 0; i = i - 1) begin
        d[i] = s[30] ^ s[27];
        s = {s[29:0], d[i]};
      end
      prbs31_64 = {d, s};
    end
  endfunction

  localparam  LOCK_BITS = $clog2(LOCK_WORDS + 1);
  localparam  LOSS_BITS = $clog2(LOSS_WORDS + 1);

  // internal registers

  reg                       inject_pending = 1'b0;

  // internal signals

  wire    [NUM_OF_LANES-1:0] lane_locked_s;
  wire    [NUM_OF_LANES-1:0] lane_err_s;

  assign m_axis_tvalid = enable;
  assign locked = &lane_locked_s;

  always @(posedge clk) begin
    if (rst == 1'b1) begin
      inject_pending <= 1'b0;
    end else if (inject_err == 1'b1) begin
      inject_pending <= 1'b1;
    end else if ((m_axis_tvalid == 1'b1) && (m_axis_tready == 1'b1)) begin
      inject_pending <= 1'b0;
    end
  end

  always @(posedge clk) begin
    word_valid <= s_axis_tvalid;
    err_pulse <= s_axis_tvalid & (|lane_err_s);
  end

  genvar n;
  generate
  for (n = 0; n < NUM_OF_LANES; n = n + 1) begin: g_lane

  // generator

  localparam [30:0] SEED = 31'h7fffffff ^ (n * 31'h01234567);
  localparam [94:0] FIRST = prbs31_64(SEED);

  reg     [30:0]    tx_state = FIRST[30:0];
  reg     [63:0]    tx_data = FIRST[94:31];

  wire    [94:0]    tx_next_s;

  assign tx_next_s = prbs31_64(tx_state);

  always @(posedge clk) begin
    if (rst == 1'b1) begin
      tx_state <= FIRST[30:0];
      tx_data <= FIRST[94:31];
    end else if ((m_axis_tvalid == 1'b1) && (m_axis_tready == 1'b1)) begin
      tx_state <= tx_next_s[30:0];
      tx_data <= tx_next_s[94:31];
    end
  end

  assign m_axis_tdata[n*64 +: 64] = {tx_data[63:1],
    tx_data[0] ^ ((n == 0) ? inject_pending : 1'b0)};

  // checker

  reg                     rx_locked = 1'b0;
  reg     [30:0]          rx_state = 'd0;
  reg     [LOCK_BITS-1:0] rx_good = 'd0;
  reg     [LOSS_BITS-1:0] rx_bad = 'd0;

  wire    [63:0]          rx_data_s;
  wire    [94:0]          rx_expected_s;
  wire                    rx_match_s;

  assign rx_data_s = s_axis_tdata[n*64 +: 64];
  assign rx_expected_s = prbs31_64(rx_state);
  // all zeros is the lock-up state of the sequence, never lock on it
  assign rx_match_s = ((rx_data_s == rx_expected_s[94:31]) &&
    (rx_state != 31'd0)) ? 1'b1 : 1'b0;
  assign lane_err_s[n] = rx_locked & ~rx_match_s;
  assign lane_locked_s[n] = rx_locked;

  always @(posedge clk) begin
    if (rst == 1'b1) begin
      rx_state <= 'd0;
      rx_good <= 'd0;
      rx_bad <= 'd0;
      rx_locked <= 1'b0;
    end else if (s_axis_tvalid == 1'b1) begin
      if (rx_locked == 1'b0) begin
        // self-synchronizing: the received word seeds the next prediction
        rx_state <= rx_data_s[30:0];
        rx_bad <= 'd0;
        if (rx_match_s == 1'b0) begin
          rx_good <= 'd0;
        end else if (rx_good == LOCK_WORDS - 1) begin
          rx_good <= 'd0;
          rx_locked <= 1'b1;
        end else begin
          rx_good <= rx_good + 1'b1;
        end
      end else begin
        // locked: run on the own sequence, a bit error is one word error
        rx_state <= rx_expected_s[30:0];
        if (rx_match_s == 1'b1) begin
          rx_bad <= 'd0;
        end else if (rx_bad == LOSS_WORDS - 1) begin
          rx_bad <= 'd0;
          rx_locked <= 1'b0;
        end else begin
          rx_bad <= rx_bad + 1'b1;
        end
      end
    end
  end

  end
  endgenerate

endmodule
