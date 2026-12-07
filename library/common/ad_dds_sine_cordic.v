// ***************************************************************************
// ***************************************************************************
// Copyright (C) 2014-2026 Analog Devices, Inc. All rights reserved.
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

module ad_dds_sine_cordic #(

  // Range = 8-24
  parameter   PHASE_DW = 16,
  // Range = 8-24
  parameter   CORDIC_DW = 16,
  // Range = N/A
  parameter   DELAY_DW  = 1
) (

  // interface

  input                        clk,
  input      [ PHASE_DW-1:0]   angle,
  output reg [CORDIC_DW-1:0]   sine,
  output reg [CORDIC_DW-1:0]   cosine,
  input      [ DELAY_DW-1:0]   ddata_in,
  output reg [ DELAY_DW-1:0]   ddata_out
);

  // Local Parameters
  localparam LUT_FSCALE = 1 << (PHASE_DW);

  // 1.64676025812 =~ system gain
  localparam X_FSCALE = 1 << (CORDIC_DW);
  localparam APROX_DW_GAIN_ERR = (CORDIC_DW < 21) ? 4 :
                                 (CORDIC_DW <= 24) ? 7 : 0;
  // ((2^N)/2)/1.647...
  localparam [CORDIC_DW-1:0] X_VALUE = ((X_FSCALE/2)/(1.64676))-APROX_DW_GAIN_ERR;

  function integer z_width;
    input integer k;
    begin
      if (k == 0)
        z_width = PHASE_DW - 1;
      else if (k == 1)
        z_width = PHASE_DW - 2;
      else
        z_width = PHASE_DW - k;
    end
  endfunction

  localparam FOLD_N = 4;
  localparam FOLD_IDX_DW = FOLD_N + 2;

  function [2*CORDIC_DW-1:0] fold_xy;
    input integer idx;
    reg [CORDIC_DW-1:0] x;
    reg [CORDIC_DW-1:0] y;
    reg [CORDIC_DW-1:0] sx;
    reg [CORDIC_DW-1:0] sy;
    reg d;
    integer k;
    integer s;
    begin
      case ((idx >> FOLD_N) & 3)
        1: begin
          x = 0;
          y = X_VALUE;
        end
        2: begin
          x = 0;
          y = -X_VALUE;
        end
        default: begin
          x = X_VALUE;
          y = 0;
        end
      endcase
      for (k = 0; k < FOLD_N; k = k + 1) begin
        d = idx[FOLD_N - 1 - k];
        sx = x;
        sy = y;
        for (s = 0; s < k; s = s + 1) begin
          sx = {sx[CORDIC_DW-1], sx[CORDIC_DW-1:1]};
          sy = {sy[CORDIC_DW-1], sy[CORDIC_DW-1:1]};
        end
        x = x + ({CORDIC_DW{~d}} ^ sy) + {{(CORDIC_DW-1){1'b0}}, ~d};
        y = y + ({CORDIC_DW{d}} ^ sx) + {{(CORDIC_DW-1){1'b0}}, d};
      end
      fold_xy = {x, y};
    end
  endfunction

  // atan(2^-k)/(2*pi) * 2^32, truncated; derived by round-shift

  function [PHASE_DW-1:0] atan_value;
    input integer k;
    reg [32:0] m;
    begin
      case (k)
         0: m = 33'd536870912;
         1: m = 33'd316933405;
         2: m = 33'd167458907;
         3: m = 33'd85004756;
         4: m = 33'd42667331;
         5: m = 33'd21354465;
         6: m = 33'd10679838;
         7: m = 33'd5340245;
         8: m = 33'd2670163;
         9: m = 33'd1335086;
        10: m = 33'd667544;
        11: m = 33'd333772;
        12: m = 33'd166886;
        13: m = 33'd83443;
        14: m = 33'd41721;
        15: m = 33'd20860;
        16: m = 33'd10430;
        17: m = 33'd5215;
        18: m = 33'd2607;
        19: m = 33'd1303;
        20: m = 33'd651;
        21: m = 33'd325;
        22: m = 33'd162;
        default: m = 33'd0;
      endcase
      m = m + (33'd1 << (31 - PHASE_DW));
      atan_value = m >> (32 - PHASE_DW);
    end
  endfunction

  // Registers Declarations

  (* dont_touch = "true" *)
  reg  [ PHASE_DW-2:0] z0  = 'd0;
  reg  [           1:0] quadrant_d = 'd0;
  (* shreg_extract = "no" *)
  reg  [FOLD_IDX_DW-2:0] fold_idx_d [1:FOLD_N-1];
  (* rom_style = "distributed", romstyle = "logic" *)
  reg  [CORDIC_DW-1:0] x_fold;
  (* rom_style = "distributed", romstyle = "logic" *)
  reg  [CORDIC_DW-1:0] y_fold;

  // Wires Declarations

  wire [CORDIC_DW-1:0] x_s       [0:CORDIC_DW-1];
  wire [CORDIC_DW-1:0] y_s       [0:CORDIC_DW-1];
  wire [ PHASE_DW-2:0] z_s       [0:CORDIC_DW-1];
  wire [ DELAY_DW-1:0] data_in_d [0:CORDIC_DW-1];
  wire [ PHASE_DW-1:0] atan_table[0:CORDIC_DW-2];
  wire [          1:0] quadrant;

  // arc tangent LUT

  genvar i;

  generate
  if ((PHASE_DW >= 8) && (PHASE_DW <= 24)) begin
    for (i=0; i < PHASE_DW-1; i=i+1) begin: atan_lut
      localparam [PHASE_DW-1:0] ATAN = atan_value(i);
      assign atan_table[i] = ATAN;
    end
  end
  endgenerate

  // pre-rotating

  // first two bits represent the quadrant in the unit circle
  assign   quadrant = angle[PHASE_DW-1:PHASE_DW-2];

  always @(posedge clk) begin
    quadrant_d <= quadrant;
  end

  always @(posedge clk) begin
    z0 <= {angle[PHASE_DW-1], angle[PHASE_DW-3:0]};
  end

  assign z_s[0] = z0;
  assign data_in_d[0] = ddata_in;

  // cordic pipeline

  // {quadrant, dir[0], ..., dir[k-1]} is aligned with stage k

  (* rom_style = "distributed", romstyle = "logic" *)
  wire [CORDIC_DW-1:0] fold_x_table [0:(1<<FOLD_IDX_DW)-1];
  (* rom_style = "distributed", romstyle = "logic" *)
  wire [CORDIC_DW-1:0] fold_y_table [0:(1<<FOLD_IDX_DW)-1];
  wire [FOLD_IDX_DW-2:0] fold_idx_s [0:FOLD_N-1];

  generate
  for (i=0; i < (1<<FOLD_IDX_DW); i=i+1) begin: fold_table
    localparam [2*CORDIC_DW-1:0] FOLD_XY = fold_xy(i);
    assign fold_x_table[i] = FOLD_XY[2*CORDIC_DW-1:CORDIC_DW];
    assign fold_y_table[i] = FOLD_XY[CORDIC_DW-1:0];
  end

  assign fold_idx_s[0] = {{(FOLD_N-1){1'b0}}, quadrant_d};

  for (i=1; i < FOLD_N; i=i+1) begin: fold_history
    always @(posedge clk) begin
      fold_idx_d[i] <= {fold_idx_s[i-1][FOLD_IDX_DW-3:0], z_s[i-1][z_width(i-1)-1]};
    end
    assign fold_idx_s[i] = fold_idx_d[i];
  end
  endgenerate

  always @(posedge clk) begin
    x_fold <= fold_x_table[{fold_idx_s[FOLD_N-1], z_s[FOLD_N-1][z_width(FOLD_N-1)-1]}];
    y_fold <= fold_y_table[{fold_idx_s[FOLD_N-1], z_s[FOLD_N-1][z_width(FOLD_N-1)-1]}];
  end

  assign x_s[FOLD_N] = x_fold;
  assign y_s[FOLD_N] = y_fold;

  generate
  for (i=0; i < PHASE_DW-1; i=i+1) begin: rotation
      localparam Z_I_DW = z_width(i);
      localparam Z_O_DW = z_width(i+1);

      wire [Z_O_DW-1:0] z_o;

      assign z_s[i+1] = {{(PHASE_DW-1-Z_O_DW){z_o[Z_O_DW-1]}}, z_o};

      if (i < FOLD_N) begin: z_only
        ad_dds_cordic_pipe #(
          .P_DW (Z_O_DW),
          .D_DW (CORDIC_DW),
          .DELAY_DW (DELAY_DW),
          .SHIFT(i)
        ) pipe (
          .clk (clk),
          .dataa_x ({CORDIC_DW{1'b0}}),
          .dataa_y ({CORDIC_DW{1'b0}}),
          .dataa_z (z_s[i][Z_O_DW-1:0]),
          .datab_z (atan_table[i][Z_O_DW-1:0]),
          .dir (z_s[i][Z_I_DW-1]),
          .result_x (),
          .result_y (),
          .result_z (z_o),
          .data_delay_in (data_in_d[i]),
          .data_delay_out (data_in_d[i+1]));
      end else begin: xyz
        ad_dds_cordic_pipe #(
          .P_DW (Z_O_DW),
          .D_DW (CORDIC_DW),
          .DELAY_DW (DELAY_DW),
          .SHIFT(i)
        ) pipe (
          .clk (clk),
          .dataa_x (x_s[i]),
          .dataa_y (y_s[i]),
          .dataa_z (z_s[i][Z_O_DW-1:0]),
          .datab_z (atan_table[i][Z_O_DW-1:0]),
          .dir (z_s[i][Z_I_DW-1]),
          .result_x (x_s[i+1]),
          .result_y (y_s[i+1]),
          .result_z (z_o),
          .data_delay_in (data_in_d[i]),
          .data_delay_out (data_in_d[i+1]));
      end
    end
  endgenerate

  // x and y are cos(angle) and sin(angle)

  always @(posedge clk) begin
    ddata_out <= data_in_d[PHASE_DW-1];
    sine <= y_s[PHASE_DW-1];
    cosine <= x_s[PHASE_DW-1];
  end

endmodule
