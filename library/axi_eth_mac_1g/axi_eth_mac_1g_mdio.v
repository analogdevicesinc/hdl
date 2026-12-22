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

// IEEE 802.3 clause 22 MDIO master, MDC = clk / (2 * (clk_div + 1))

module axi_eth_mac_1g_mdio (

  input                   clk,
  input                   resetn,

  input       [ 5:0]      clk_div,
  input                   start,
  input                   op_read,
  input       [ 4:0]      phy_addr,
  input       [ 4:0]      reg_addr,
  input       [15:0]      wr_data,
  output  reg [15:0]      rd_data = 'd0,
  output                  ready,

  output  reg             mdc = 'd0,
  input                   mdio_i,
  output  reg             mdio_o = 'd1,
  output  reg             mdio_t = 'd1
);

  // internal registers

  reg               busy = 'd0;
  reg               read = 'd0;
  reg     [ 5:0]    div_count = 'd0;
  reg     [ 6:0]    bit_count = 'd0;
  reg     [63:0]    shift = 'd0;

  // internal signals

  wire              tick_s;
  wire    [63:0]    frame_s;

  assign ready = ~busy;

  // preamble, start, opcode, phy, reg, turnaround, data

  assign frame_s = {32'hffffffff, 2'b01, op_read, ~op_read, phy_addr, reg_addr,
                    (op_read ? 2'b11 : 2'b10), (op_read ? 16'hffff : wr_data)};
  assign tick_s = (div_count == 6'd0) ? 1'b1 : 1'b0;

  always @(posedge clk) begin
    if (resetn == 1'b0) begin
      busy <= 1'b0;
      read <= 1'b0;
      div_count <= 'd0;
      bit_count <= 'd0;
      shift <= 'd0;
      rd_data <= 'd0;
      mdc <= 1'b0;
      mdio_o <= 1'b1;
      mdio_t <= 1'b1;
    end else if (busy == 1'b0) begin
      mdc <= 1'b0;
      mdio_t <= 1'b1;
      div_count <= clk_div;
      if (start == 1'b1) begin
        busy <= 1'b1;
        read <= op_read;
        bit_count <= 'd0;
        shift <= {frame_s[62:0], 1'b1};
        mdio_o <= frame_s[63];
        mdio_t <= 1'b0;
      end
    end else begin
      div_count <= (tick_s == 1'b1) ? clk_div : div_count - 1'b1;
      if (tick_s == 1'b1) begin
        mdc <= ~mdc;
        if (mdc == 1'b0) begin
          // rising edge, the phy drives read data after the previous one
          if ((read == 1'b1) && (bit_count >= 7'd48) && (bit_count <= 7'd63)) begin
            rd_data <= {rd_data[14:0], mdio_i};
          end
        end else begin
          // falling edge, present the next bit
          bit_count <= bit_count + 1'b1;
          mdio_o <= shift[63];
          shift <= {shift[62:0], 1'b1};
          if ((read == 1'b1) && (bit_count >= 7'd45)) begin
            mdio_t <= 1'b1;
          end
          if (bit_count == 7'd64) begin
            busy <= 1'b0;
            mdio_t <= 1'b1;
          end
        end
      end
    end
  end

endmodule
