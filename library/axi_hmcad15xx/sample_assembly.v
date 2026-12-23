// ***************************************************************************
// ***************************************************************************
// Copyright (C) 2025-2026 Analog Devices, Inc. All rights reserved.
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

module sample_assembly (
   input         clk,
   input  [7:0]  frame,
   input  [7:0]  data_in,
   input  [1:0]  resolution,
   input         lvds16,      // 16-bit LVDS output mode, overrides resolution
   output        data_en,
   output [15:0] data_out
);

   //==========================================================================
   // Signal declarations
   //==========================================================================
   reg  [7:0]  data_in_reg;
   reg  [7:0]  frame_in_reg;
   reg  [6:0]  carry_reg;
   reg  [15:0] data_int_reg;
   reg         data_int_rdy;
   reg  [15:0] data_out_reg;
   reg  [15:0] sample14_reg;
   reg  [15:0] sample12_reg;
   reg  [15:0] sample8_reg;
   reg  [15:0] sample16_reg;
   reg  [15:0] hist_reg;   // previous two 8-bit chunks, oldest in [7:0]

   // Last three chunks in arrival order, oldest bit in v24[0]
   wire [23:0] v24 = {data_in_reg, hist_reg};

   function [15:0] rev16 (input [15:0] x);
      integer k;
      begin
         for (k = 0; k < 16; k = k + 1)
            rev16[k] = x[15-k];
      end
   endfunction

   //==========================================================================
   // Register input data
   //==========================================================================
   always @(posedge clk)
      begin
         frame_in_reg <= frame;
         data_in_reg  <= data_in;
         hist_reg     <= {data_in_reg, hist_reg[15:8]};
      end

   //==========================================================================
   // Process data for each configuration
   //==========================================================================
   always @(posedge clk) begin
      if(lvds16) begin  // 16-bits
         // Frame clock is 8 ones followed by 8 zeros (16 bit times) and the
         // data arrives 8 bits at a time, so a word spans three chunks. A word
         // completes in the chunk whose oldest frame bit is 0. The number of
         // trailing zeros of the frame window (s) is the number of bits of the
         // current chunk that still belong to the word, so the word is
         // v24[s+15:s] (D0 is the first bit received).
         case(frame_in_reg)
            8'b00000000: // s = 8
               begin
                  data_int_reg <= rev16(v24[23:8]);
                  data_int_rdy <= 1;
               end
            8'b10000000: // s = 7
               begin
                  data_int_reg <= rev16(v24[22:7]);
                  data_int_rdy <= 1;
               end
            8'b11000000: // s = 6
               begin
                  data_int_reg <= rev16(v24[21:6]);
                  data_int_rdy <= 1;
               end
            8'b11100000: // s = 5
               begin
                  data_int_reg <= rev16(v24[20:5]);
                  data_int_rdy <= 1;
               end
            8'b11110000: // s = 4
               begin
                  data_int_reg <= rev16(v24[19:4]);
                  data_int_rdy <= 1;
               end
            8'b11111000: // s = 3
               begin
                  data_int_reg <= rev16(v24[18:3]);
                  data_int_rdy <= 1;
               end
            8'b11111100: // s = 2
               begin
                  data_int_reg <= rev16(v24[17:2]);
                  data_int_rdy <= 1;
               end
            8'b11111110: // s = 1
               begin
                  data_int_reg <= rev16(v24[16:1]);
                  data_int_rdy <= 1;
               end
            default:
                  data_int_rdy <= 0;
         endcase
      end else if(resolution == 2'b11) begin  // 14-bits
         case(frame_in_reg)
            8'b01111111: // 0
               begin
                  data_int_reg[15] <= data_in_reg[0]; //D0
                  data_int_reg[14] <= data_in_reg[1];
                  data_int_reg[13] <= data_in_reg[2];
                  data_int_reg[12] <= data_in_reg[3];
                  data_int_reg[11] <= data_in_reg[4];
                  data_int_reg[10] <= data_in_reg[5];
                  data_int_reg[9]  <= data_in_reg[6];
                  data_int_reg[8]  <= data_in_reg[7]; //D7
                  data_int_rdy     <= 0;
               end
            8'b00111111: // 1
               begin
                  data_int_reg[15] <= carry_reg[0];   //D0 from carry
                  data_int_reg[14] <= data_in_reg[0]; //D1
                  data_int_reg[13] <= data_in_reg[1];
                  data_int_reg[12] <= data_in_reg[2];
                  data_int_reg[11] <= data_in_reg[3];
                  data_int_reg[10] <= data_in_reg[4];
                  data_int_reg[9]  <= data_in_reg[5];
                  data_int_reg[8]  <= data_in_reg[6];
                  data_int_reg[7]  <= data_in_reg[7]; //D8
                  data_int_rdy     <= 0;
               end
            8'b00011111: // 2
               begin
                  data_int_reg[15] <= carry_reg[1];   //D0 from carry
                  data_int_reg[14] <= carry_reg[0];   //D1 from carry
                  data_int_reg[13] <= data_in_reg[0]; //D2
                  data_int_reg[12] <= data_in_reg[1];
                  data_int_reg[11] <= data_in_reg[2];
                  data_int_reg[10] <= data_in_reg[3];
                  data_int_reg[9]  <= data_in_reg[4];
                  data_int_reg[8]  <= data_in_reg[5];
                  data_int_reg[7]  <= data_in_reg[6];
                  data_int_reg[6]  <= data_in_reg[7]; //D9
                  data_int_rdy     <= 0;
               end
            8'b00001111: // 3
               begin
                  data_int_reg[15] <= carry_reg[2];   //D0 from carry
                  data_int_reg[14] <= carry_reg[1];
                  data_int_reg[13] <= carry_reg[0];   //D2 from carry
                  data_int_reg[12] <= data_in_reg[0]; //D3
                  data_int_reg[11] <= data_in_reg[1];
                  data_int_reg[10] <= data_in_reg[2];
                  data_int_reg[9]  <= data_in_reg[3];
                  data_int_reg[8]  <= data_in_reg[4];
                  data_int_reg[7]  <= data_in_reg[5];
                  data_int_reg[6]  <= data_in_reg[6];
                  data_int_reg[5]  <= data_in_reg[7]; //D10
                  data_int_rdy     <= 0;
               end
            8'b00000111: // 4
               begin
                  data_int_reg[15] <= carry_reg[3];   //D0 from carry
                  data_int_reg[14] <= carry_reg[2];
                  data_int_reg[13] <= carry_reg[1];
                  data_int_reg[12] <= carry_reg[0];   //D3 from carry
                  data_int_reg[11] <= data_in_reg[0]; //D4
                  data_int_reg[10] <= data_in_reg[1];
                  data_int_reg[9]  <= data_in_reg[2];
                  data_int_reg[8]  <= data_in_reg[3];
                  data_int_reg[7]  <= data_in_reg[4];
                  data_int_reg[6]  <= data_in_reg[5];
                  data_int_reg[5]  <= data_in_reg[6];
                  data_int_reg[4]  <= data_in_reg[7]; //D11
                  data_int_rdy     <= 0;
               end
            8'b00000011: // 5
               begin
                  data_int_reg[15] <= carry_reg[4];   //D0 from carry
                  data_int_reg[14] <= carry_reg[3];
                  data_int_reg[13] <= carry_reg[2];
                  data_int_reg[12] <= carry_reg[1];
                  data_int_reg[11] <= carry_reg[0];   //D4 from carry
                  data_int_reg[10] <= data_in_reg[0]; //D5
                  data_int_reg[9]  <= data_in_reg[1];
                  data_int_reg[8]  <= data_in_reg[2];
                  data_int_reg[7]  <= data_in_reg[3];
                  data_int_reg[6]  <= data_in_reg[4];
                  data_int_reg[5]  <= data_in_reg[5];
                  data_int_reg[4]  <= data_in_reg[6];
                  data_int_reg[3]  <= data_in_reg[7]; //D12
                  data_int_rdy     <= 0;
               end
            8'b00000001: // 6
               begin
                  data_int_reg[15] <= carry_reg[5];   //D0 from carry
                  data_int_reg[14] <= carry_reg[4];
                  data_int_reg[13] <= carry_reg[3];
                  data_int_reg[12] <= carry_reg[2];
                  data_int_reg[11] <= carry_reg[1];
                  data_int_reg[10] <= carry_reg[0];   //D5 from carry
                  data_int_reg[9]  <= data_in_reg[0]; //D6
                  data_int_reg[8]  <= data_in_reg[1];
                  data_int_reg[7]  <= data_in_reg[2];
                  data_int_reg[6]  <= data_in_reg[3];
                  data_int_reg[5]  <= data_in_reg[4];
                  data_int_reg[4]  <= data_in_reg[5];
                  data_int_reg[3]  <= data_in_reg[6];
                  data_int_reg[2]  <= data_in_reg[7]; //D13
                  data_int_rdy     <= 1;
               end
            8'b10000000: // 7
               begin
                  data_int_reg[15] <= carry_reg[6];   //D0 from carry
                  data_int_reg[14] <= carry_reg[5];
                  data_int_reg[13] <= carry_reg[4];
                  data_int_reg[12] <= carry_reg[3];
                  data_int_reg[11] <= carry_reg[2];
                  data_int_reg[10] <= carry_reg[1];
                  data_int_reg[9]  <= carry_reg[0];   //D6 from carry
                  data_int_reg[8]  <= data_in_reg[0]; //D7
                  data_int_reg[7]  <= data_in_reg[1];
                  data_int_reg[6]  <= data_in_reg[2];
                  data_int_reg[5]  <= data_in_reg[3];
                  data_int_reg[4]  <= data_in_reg[4];
                  data_int_reg[3]  <= data_in_reg[5];
                  data_int_reg[2]  <= data_in_reg[6]; //D13
                  carry_reg[0]     <= data_in_reg[7]; //D0 to carry
                  data_int_rdy     <= 1;
               end
            8'b11000000: // 8
               begin
                  data_int_reg[7]  <= data_in_reg[0]; //D8
                  data_int_reg[6]  <= data_in_reg[1];
                  data_int_reg[5]  <= data_in_reg[2];
                  data_int_reg[4]  <= data_in_reg[3];
                  data_int_reg[3]  <= data_in_reg[4];
                  data_int_reg[2]  <= data_in_reg[5]; //D13
                  carry_reg[1]     <= data_in_reg[6]; //D0 to carry
                  carry_reg[0]     <= data_in_reg[7]; //D1 to carry
                  data_int_rdy     <= 1;
               end
            8'b11100000: // 9
               begin
                  data_int_reg[6]  <= data_in_reg[0]; //D9
                  data_int_reg[5]  <= data_in_reg[1];
                  data_int_reg[4]  <= data_in_reg[2];
                  data_int_reg[3]  <= data_in_reg[3];
                  data_int_reg[2]  <= data_in_reg[4]; //D13
                  carry_reg[2]     <= data_in_reg[5]; //D0 to carry
                  carry_reg[1]     <= data_in_reg[6];
                  carry_reg[0]     <= data_in_reg[7]; //D2 to carry
                  data_int_rdy     <= 1;
               end
            8'b11110000: // 10
               begin
                  data_int_reg[5]  <= data_in_reg[0]; //D10
                  data_int_reg[4]  <= data_in_reg[1];
                  data_int_reg[3]  <= data_in_reg[2];
                  data_int_reg[2]  <= data_in_reg[3]; //D13
                  carry_reg[3]     <= data_in_reg[4]; //D0 to carry
                  carry_reg[2]     <= data_in_reg[5];
                  carry_reg[1]     <= data_in_reg[6];
                  carry_reg[0]     <= data_in_reg[7]; //D3 to carry
                  data_int_rdy     <= 1;
               end
            8'b11111000: // 11
               begin
                  data_int_reg[4]  <= data_in_reg[0]; //D11
                  data_int_reg[3]  <= data_in_reg[1];
                  data_int_reg[2]  <= data_in_reg[2]; //D13
                  carry_reg[4]     <= data_in_reg[3]; //D0 to carry
                  carry_reg[3]     <= data_in_reg[4];
                  carry_reg[2]     <= data_in_reg[5];
                  carry_reg[1]     <= data_in_reg[6];
                  carry_reg[0]     <= data_in_reg[7]; //D4 to carry
                  data_int_rdy     <= 1;
               end
            8'b11111100: // 12
               begin
                  data_int_reg[3]  <= data_in_reg[0]; //D12
                  data_int_reg[2]  <= data_in_reg[1]; //D13
                  carry_reg[5]     <= data_in_reg[2]; //D0 to carry
                  carry_reg[4]     <= data_in_reg[3];
                  carry_reg[3]     <= data_in_reg[4];
                  carry_reg[2]     <= data_in_reg[5];
                  carry_reg[1]     <= data_in_reg[6];
                  carry_reg[0]     <= data_in_reg[7]; //D5 to carry
                  data_int_rdy     <= 1;
               end
            8'b11111110: // 13
               begin
                  data_int_reg[2]  <= data_in_reg[0]; //D13
                  carry_reg[6]     <= data_in_reg[1]; //D0 to carry
                  carry_reg[5]     <= data_in_reg[2];
                  carry_reg[4]     <= data_in_reg[3];
                  carry_reg[3]     <= data_in_reg[4];
                  carry_reg[2]     <= data_in_reg[5];
                  carry_reg[1]     <= data_in_reg[6];
                  carry_reg[0]     <= data_in_reg[7]; //D6 to carry
                  data_int_rdy     <= 1;
               end
            default:
                  data_int_rdy     <= 0;
         endcase
         data_int_reg[1] <= 0;
         data_int_reg[0] <= 0;
      end else if(resolution == 2'b10) begin  // 12-bits
         case(frame_in_reg)
            8'b00111111: // 0
               begin
                  data_int_reg[15] <=  data_in_reg[0]; //D0
                  data_int_reg[14] <=  data_in_reg[1];
                  data_int_reg[13] <=  data_in_reg[2];
                  data_int_reg[12] <=  data_in_reg[3];
                  data_int_reg[11] <=  data_in_reg[4];
                  data_int_reg[10] <=  data_in_reg[5];
                  data_int_reg[9]  <=  data_in_reg[6];
                  data_int_reg[8]  <=  data_in_reg[7]; //D7
                  data_int_rdy     <=  0;
               end
            8'b00011111: // 1
               begin
                  data_int_reg[15] <=  carry_reg[0];   //D0 from carry
                  data_int_reg[14] <=  data_in_reg[0]; //D1
                  data_int_reg[13] <=  data_in_reg[1];
                  data_int_reg[12] <=  data_in_reg[2];
                  data_int_reg[11] <=  data_in_reg[3];
                  data_int_reg[10] <=  data_in_reg[4];
                  data_int_reg[9]  <=  data_in_reg[5];
                  data_int_reg[8]  <=  data_in_reg[6];
                  data_int_reg[7]  <=  data_in_reg[7]; //D8
                  data_int_rdy     <=  0;
               end
            8'b00001111: // 2
               begin
                  data_int_reg[15] <=  carry_reg[1];   //D0 from carry
                  data_int_reg[14] <=  carry_reg[0];   //D1 from carry
                  data_int_reg[13] <=  data_in_reg[0]; //D2
                  data_int_reg[12] <=  data_in_reg[1];
                  data_int_reg[11] <=  data_in_reg[2];
                  data_int_reg[10] <=  data_in_reg[3];
                  data_int_reg[9]  <=  data_in_reg[4];
                  data_int_reg[8]  <=  data_in_reg[5];
                  data_int_reg[7]  <=  data_in_reg[6];
                  data_int_reg[6]  <=  data_in_reg[7]; //D9
                  data_int_rdy     <=  0;
               end
            8'b00000111: // 3
               begin
                  data_int_reg[15] <=  carry_reg[2];    //D0 from carry
                  data_int_reg[14] <=  carry_reg[1];
                  data_int_reg[13] <=  carry_reg[0];   //D2 from carry
                  data_int_reg[12] <=  data_in_reg[0]; //D3
                  data_int_reg[11] <=  data_in_reg[1];
                  data_int_reg[10] <=  data_in_reg[2];
                  data_int_reg[9]  <=  data_in_reg[3];
                  data_int_reg[8]  <=  data_in_reg[4];
                  data_int_reg[7]  <=  data_in_reg[5];
                  data_int_reg[6]  <=  data_in_reg[6];
                  data_int_reg[5]  <=  data_in_reg[7]; //D10
                  data_int_rdy     <=  0;
               end
            8'b00000011: // 4
               begin
                  data_int_reg[15] <=  carry_reg[3];   //D0 from carry
                  data_int_reg[14] <=  carry_reg[2];
                  data_int_reg[13] <=  carry_reg[1];
                  data_int_reg[12] <=  carry_reg[0];   //D3 from carry
                  data_int_reg[11] <=  data_in_reg[0]; //D4
                  data_int_reg[10] <=  data_in_reg[1];
                  data_int_reg[9]  <=  data_in_reg[2];
                  data_int_reg[8]  <=  data_in_reg[3];
                  data_int_reg[7]  <=  data_in_reg[4];
                  data_int_reg[6]  <=  data_in_reg[5];
                  data_int_reg[5]  <=  data_in_reg[6];
                  data_int_reg[4]  <=  data_in_reg[7]; //D11
                  data_int_rdy     <=  1;
               end
            8'b10000001: // 5
               begin
                  data_int_reg[15] <=  carry_reg[4];   //D0 from carry
                  data_int_reg[14] <=  carry_reg[3];
                  data_int_reg[13] <=  carry_reg[2];
                  data_int_reg[12] <=  carry_reg[1];
                  data_int_reg[11] <=  carry_reg[0];   //D4 from carry
                  data_int_reg[10] <=  data_in_reg[0]; //D5
                  data_int_reg[9]  <=  data_in_reg[1];
                  data_int_reg[8]  <=  data_in_reg[2];
                  data_int_reg[7]  <=  data_in_reg[3];
                  data_int_reg[6]  <=  data_in_reg[4];
                  data_int_reg[5]  <=  data_in_reg[5];
                  data_int_reg[4]  <=  data_in_reg[6]; //D11
                  carry_reg[0]     <=  data_in_reg[7]; //D0 to carry
                  data_int_rdy     <=  1;
               end
            8'b11000000: // 6
               begin
                  data_int_reg[15] <=  carry_reg[5];   //D0 from carry
                  data_int_reg[14] <=  carry_reg[4];
                  data_int_reg[13] <=  carry_reg[3];
                  data_int_reg[12] <=  carry_reg[2];
                  data_int_reg[11] <=  carry_reg[1];
                  data_int_reg[10] <=  carry_reg[0];   //D5 from carry
                  data_int_reg[9]  <=  data_in_reg[0]; //D6
                  data_int_reg[8]  <=  data_in_reg[1];
                  data_int_reg[7]  <=  data_in_reg[2];
                  data_int_reg[6]  <=  data_in_reg[3];
                  data_int_reg[5]  <=  data_in_reg[4];
                  data_int_reg[4]  <=  data_in_reg[5]; //D11
                  carry_reg[1]     <=  data_in_reg[6]; //D0 to carry
                  carry_reg[0]     <=  data_in_reg[7]; //D1 to carry
                  data_int_rdy     <=  1;
               end
            8'b11100000: // 7
               begin
                  data_int_reg[15] <=  carry_reg[6];   //D0 from carry
                  data_int_reg[14] <=  carry_reg[5];
                  data_int_reg[13] <=  carry_reg[4];
                  data_int_reg[12] <=  carry_reg[3];
                  data_int_reg[11] <=  carry_reg[2];
                  data_int_reg[10] <=  carry_reg[1];
                  data_int_reg[9]  <=  carry_reg[0];   //D6 from carry
                  data_int_reg[8]  <=  data_in_reg[0]; //D7
                  data_int_reg[7]  <=  data_in_reg[1];
                  data_int_reg[6]  <=  data_in_reg[2];
                  data_int_reg[5]  <=  data_in_reg[3];
                  data_int_reg[4]  <=  data_in_reg[4]; //D11
                  carry_reg[2]     <=  data_in_reg[5]; //D0 to carry
                  carry_reg[1]     <=  data_in_reg[6];
                  carry_reg[0]     <=  data_in_reg[7]; //D2 to carry
                  data_int_rdy     <=  1;
               end
            8'b11110000: // 8
               begin
                  data_int_reg[7]  <=  data_in_reg[0]; //D8
                  data_int_reg[6]  <=  data_in_reg[1];
                  data_int_reg[5]  <=  data_in_reg[2];
                  data_int_reg[4]  <=  data_in_reg[3]; //D11
                  carry_reg[3]     <=  data_in_reg[4]; //D0 to carry
                  carry_reg[2]     <=  data_in_reg[5];
                  carry_reg[1]     <=  data_in_reg[6];
                  carry_reg[0]     <=  data_in_reg[7]; //D3 to carry
                  data_int_rdy     <=  1;
               end
            8'b11111000: // 9
               begin
                  data_int_reg[6]  <=  data_in_reg[0]; //D9
                  data_int_reg[5]  <=  data_in_reg[1];
                  data_int_reg[4]  <=  data_in_reg[2]; //D11
                  carry_reg[4]     <=  data_in_reg[3]; //D0 to carry
                  carry_reg[3]     <=  data_in_reg[4];
                  carry_reg[2]     <=  data_in_reg[5];
                  carry_reg[1]     <=  data_in_reg[6];
                  carry_reg[0]     <=  data_in_reg[7]; //D4 to carry
                  data_int_rdy     <=  1;
               end
            8'b11111100: // 10
               begin
                  data_int_reg[5]  <=  data_in_reg[0]; //D10
                  data_int_reg[4]  <=  data_in_reg[1]; //D11
                  carry_reg[5]     <=  data_in_reg[2]; //D0 to carry
                  carry_reg[4]     <=  data_in_reg[3];
                  carry_reg[3]     <=  data_in_reg[4];
                  carry_reg[2]     <=  data_in_reg[5];
                  carry_reg[1]     <=  data_in_reg[6];
                  carry_reg[0]     <=  data_in_reg[7]; //D5 to carry
                  data_int_rdy     <=  1;
               end
            8'b01111110: // 11
               begin
                  data_int_reg[4]  <=  data_in_reg[0];//D11
                  carry_reg[6]     <=  data_in_reg[1];//D0 to carry
                  carry_reg[5]     <=  data_in_reg[2];
                  carry_reg[4]     <=  data_in_reg[3];
                  carry_reg[3]     <=  data_in_reg[4];
                  carry_reg[2]     <=  data_in_reg[5];
                  carry_reg[1]     <=  data_in_reg[6];
                  carry_reg[0]     <=  data_in_reg[7];//D6 to carry
                  data_int_rdy     <=  1;
               end
            default:
                  data_int_rdy     <= 0;
         endcase
         data_int_reg[3] <= 0;
         data_int_reg[2] <= 0;
         data_int_reg[1] <= 0;
         data_int_reg[0] <= 0;
      end else if(resolution == 2'b00  || resolution == 2'b01 ) begin  // 8-bits or dual 8-bit
         case(frame_in_reg)
            8'b00001111: // 0
               begin
                  data_int_reg[15] <= data_in_reg[0]; //D0
                  data_int_reg[14] <= data_in_reg[1];
                  data_int_reg[13] <= data_in_reg[2];
                  data_int_reg[12] <= data_in_reg[3];
                  data_int_reg[11] <= data_in_reg[4];
                  data_int_reg[10] <= data_in_reg[5];
                  data_int_reg[9]  <= data_in_reg[6];
                  data_int_reg[8]  <= data_in_reg[7]; //D7
                  data_int_rdy     <= 1;
               end
            8'b10000111: // 1
               begin
                  data_int_reg[15] <= carry_reg[0];   //D0 from carry
                  data_int_reg[14] <= data_in_reg[0]; //D1
                  data_int_reg[13] <= data_in_reg[1];
                  data_int_reg[12] <= data_in_reg[2];
                  data_int_reg[11] <= data_in_reg[3];
                  data_int_reg[10] <= data_in_reg[4];
                  data_int_reg[9]  <= data_in_reg[5];
                  data_int_reg[8]  <= data_in_reg[6]; //D7
                  carry_reg[0]     <= data_in_reg[7]; //D0 to carry
                  data_int_rdy     <= 1;
               end
            8'b11000011: // 2
               begin
                  data_int_reg[15] <= carry_reg[1];   //D0 from carry
                  data_int_reg[14] <= carry_reg[0];   //D1 from carry
                  data_int_reg[13] <= data_in_reg[0]; //D2
                  data_int_reg[12] <= data_in_reg[1];
                  data_int_reg[11] <= data_in_reg[2];
                  data_int_reg[10] <= data_in_reg[3];
                  data_int_reg[9]  <= data_in_reg[4];
                  data_int_reg[8]  <= data_in_reg[5]; //D7
                  carry_reg[1]     <= data_in_reg[6]; //D0 to carry
                  carry_reg[0]     <= data_in_reg[7]; //D1 to carry
                  data_int_rdy     <= 1;
               end
            8'b11100001: // 3
               begin
                  data_int_reg[15] <= carry_reg[2];   //D0 from carry
                  data_int_reg[14] <= carry_reg[1];
                  data_int_reg[13] <= carry_reg[0];   //D2 from carry
                  data_int_reg[12] <= data_in_reg[0]; //D3
                  data_int_reg[11] <= data_in_reg[1];
                  data_int_reg[10] <= data_in_reg[2];
                  data_int_reg[9]  <= data_in_reg[3];
                  data_int_reg[8]  <= data_in_reg[4]; //D7
                  carry_reg[2]     <= data_in_reg[5]; //D0 to carry
                  carry_reg[1]     <= data_in_reg[6];
                  carry_reg[0]     <= data_in_reg[7]; //D2 to carry
                  data_int_rdy     <= 1;
               end
            8'b11110000: // 4
               begin
                  data_int_reg[15] <= carry_reg[3];   //D0 from carry
                  data_int_reg[14] <= carry_reg[2];
                  data_int_reg[13] <= carry_reg[1];
                  data_int_reg[12] <= carry_reg[0];   //D3 from carry
                  data_int_reg[11] <= data_in_reg[0]; //D4
                  data_int_reg[10] <= data_in_reg[1];
                  data_int_reg[9]  <= data_in_reg[2];
                  data_int_reg[8]  <= data_in_reg[3]; //D7
                  carry_reg[3]     <= data_in_reg[4]; //D0 to carry
                  carry_reg[2]     <= data_in_reg[5];
                  carry_reg[1]     <= data_in_reg[6];
                  carry_reg[0]     <= data_in_reg[7]; //D3 to carry
                  data_int_rdy     <= 1;
               end
            8'b01111000: // 5
               begin
                  data_int_reg[15] <= carry_reg[4];   //D0 from carry
                  data_int_reg[14] <= carry_reg[3];
                  data_int_reg[13] <= carry_reg[2];
                  data_int_reg[12] <= carry_reg[1];
                  data_int_reg[11] <= carry_reg[0];   //D4 from carry
                  data_int_reg[10] <= data_in_reg[0]; //D5
                  data_int_reg[9]  <= data_in_reg[1];
                  data_int_reg[8]  <= data_in_reg[2]; //D7
                  carry_reg[4]     <= data_in_reg[3]; //D0 to carry
                  carry_reg[3]     <= data_in_reg[4];
                  carry_reg[2]     <= data_in_reg[5];
                  carry_reg[1]     <= data_in_reg[6];
                  carry_reg[0]     <= data_in_reg[7]; //D4 to carry
                  data_int_rdy     <= 1;
               end
            8'b00111100: // 6
               begin
                  data_int_reg[15] <= carry_reg[5];   //D0 from carry
                  data_int_reg[14] <= carry_reg[4];
                  data_int_reg[13] <= carry_reg[3];
                  data_int_reg[12] <= carry_reg[2];
                  data_int_reg[11] <= carry_reg[1];
                  data_int_reg[10] <= carry_reg[0];   //D5 from carry
                  data_int_reg[9]  <= data_in_reg[0]; //D6
                  data_int_reg[8]  <= data_in_reg[1]; //D7
                  carry_reg[5]     <= data_in_reg[2]; //D0 to carry
                  carry_reg[4]     <= data_in_reg[3];
                  carry_reg[3]     <= data_in_reg[4];
                  carry_reg[2]     <= data_in_reg[5];
                  carry_reg[1]     <= data_in_reg[6];
                  carry_reg[0]     <= data_in_reg[7]; //D5 to carry
                  data_int_rdy     <= 1;
               end
            8'b00011110: // 7
               begin
                  data_int_reg[15] <= carry_reg[6];   //D0 from carry
                  data_int_reg[14] <= carry_reg[5];
                  data_int_reg[13] <= carry_reg[4];
                  data_int_reg[12] <= carry_reg[3];
                  data_int_reg[11] <= carry_reg[2];
                  data_int_reg[10] <= carry_reg[1];
                  data_int_reg[9]  <= carry_reg[0];   //D6 from carry
                  data_int_reg[8]  <= data_in_reg[0]; //D7
                  carry_reg[6]     <= data_in_reg[1]; //D0 to carry
                  carry_reg[5]     <= data_in_reg[2];
                  carry_reg[4]     <= data_in_reg[3];
                  carry_reg[3]     <= data_in_reg[4];
                  carry_reg[2]     <= data_in_reg[5];
                  carry_reg[1]     <= data_in_reg[6];
                  carry_reg[0]     <= data_in_reg[7]; //D6 to carry
                  data_int_rdy     <= 1;
               end
            default:
                  data_int_rdy     <= 0;
         endcase
         data_int_reg[7] <= 0;
         data_int_reg[6] <= 0;
         data_int_reg[5] <= 0;
         data_int_reg[4] <= 0;
         data_int_reg[3] <= 0;
         data_int_reg[2] <= 0;
         data_int_reg[1] <= 0;
         data_int_reg[0] <= 0;
      end else begin  // Resolution control invalid
         data_int_reg <= 16'b0;
         data_int_rdy <= 1'b0;
      end
   end

   //==========================================================================
   // Register output data for each configuration, MSB justified
   //==========================================================================
   always @(posedge clk) begin
      if(data_int_rdy) begin
         sample14_reg <= {data_int_reg[2],
                          data_int_reg[3],
                          data_int_reg[4],
                          data_int_reg[5],
                          data_int_reg[6],
                          data_int_reg[7],
                          data_int_reg[8],
                          data_int_reg[9],
                          data_int_reg[10],
                          data_int_reg[11],
                          data_int_reg[12],
                          data_int_reg[13],
                          data_int_reg[14],
                          data_int_reg[15], 2'b0};
         sample12_reg <= {data_int_reg[4],
                          data_int_reg[5],
                          data_int_reg[6],
                          data_int_reg[7],
                          data_int_reg[8],
                          data_int_reg[9],
                          data_int_reg[10],
                          data_int_reg[11],
                          data_int_reg[12],
                          data_int_reg[13],
                          data_int_reg[14],
                          data_int_reg[15], 4'b0};
         sample16_reg <= rev16(data_int_reg);
         sample8_reg  <= {sample8_reg[7:0],
                          data_int_reg[8],
                          data_int_reg[9],
                          data_int_reg[10],
                          data_int_reg[11],
                          data_int_reg[12],
                          data_int_reg[13],
                          data_int_reg[14],
                          data_int_reg[15]};
      end
   end

   always @(posedge clk) begin
      if(lvds16) begin                       // 16-bits
         data_out_reg <= sample16_reg;
      end else if(resolution == 2'b11) begin // 14-bits
         data_out_reg <= sample14_reg;
      end else if(resolution == 2'b10) begin // 12-bits
         data_out_reg <= sample12_reg;
      end else begin                         //  8-bits
         data_out_reg <= sample8_reg;
      end
   end

   assign data_en  = data_int_rdy;
   assign data_out = data_out_reg;

endmodule
