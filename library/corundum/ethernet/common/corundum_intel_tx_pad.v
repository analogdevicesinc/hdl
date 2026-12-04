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

/*
 * Pads TX frames to 60 bytes, as cmac_pad does for the VCU118 CMAC: eth_f
 * returns no 2-step timestamp for runts it pads itself. Works at any bus
 * width; short frames are extended with zero beats while s_axis is held.
 */

`timescale 1ns/100ps

module corundum_intel_tx_pad #(
  parameter DATA_WIDTH = 64,
  parameter KEEP_WIDTH = DATA_WIDTH/8,
  parameter USER_WIDTH = 1,
  parameter MIN_LEN = 60
) (
  input                   clk,
  input                   rst,

  input  [DATA_WIDTH-1:0] s_axis_tdata,
  input  [KEEP_WIDTH-1:0] s_axis_tkeep,
  input                   s_axis_tvalid,
  output                  s_axis_tready,
  input                   s_axis_tlast,
  input  [USER_WIDTH-1:0] s_axis_tuser,

  output [DATA_WIDTH-1:0] m_axis_tdata,
  output [KEEP_WIDTH-1:0] m_axis_tkeep,
  output                  m_axis_tvalid,
  input                   m_axis_tready,
  output                  m_axis_tlast,
  output [USER_WIDTH-1:0] m_axis_tuser
);

  localparam PAD_BEATS = (MIN_LEN + KEEP_WIDTH - 1) / KEEP_WIDTH;
  localparam BEAT_WIDTH = $clog2(PAD_BEATS + 1);

  reg  [BEAT_WIDTH-1:0] beat = 0;
  reg                   fill = 1'b0;
  reg  [USER_WIDTH-1:0] fill_user = 0;
  wire [KEEP_WIDTH-1:0] min_keep;

  wire short = beat < PAD_BEATS - 1;

  // beat counts up to PAD_BEATS, where min_keep becomes all zero
  genvar b;
  generate
  for (b = 0; b < KEEP_WIDTH; b = b + 1) begin : byte_mask
    assign min_keep[b] = beat * KEEP_WIDTH + b < MIN_LEN;
    assign m_axis_tdata[b*8 +: 8] = !fill && s_axis_tkeep[b] ? s_axis_tdata[b*8 +: 8] : 8'd0;
  end
  endgenerate

  assign m_axis_tkeep = fill ? min_keep : s_axis_tkeep | min_keep;
  assign m_axis_tvalid = fill || s_axis_tvalid;
  assign m_axis_tlast = fill ? !short : s_axis_tlast && !short;
  assign m_axis_tuser = fill ? fill_user : s_axis_tuser;
  assign s_axis_tready = !fill && m_axis_tready;

  always @(posedge clk) begin
    if (rst) begin
      beat <= 0;
      fill <= 1'b0;
    end else if (m_axis_tvalid && m_axis_tready) begin
      if (m_axis_tlast) begin
        beat <= 0;
        fill <= 1'b0;
      end else begin
        if (beat < PAD_BEATS)
          beat <= beat + 1;
        if (!fill && s_axis_tlast) begin
          fill <= 1'b1;
          fill_user <= s_axis_tuser;
        end
      end
    end
  end

endmodule
