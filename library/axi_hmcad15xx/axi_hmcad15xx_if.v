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

module axi_hmcad15xx_if #(
  parameter          DRP_WIDTH = 5,
  parameter          NUM_LANES = 9,  // Data lanes + frame lane
  parameter          FPGA_TECHNOLOGY = 0,
  parameter          IODELAY_CTRL = 0,
  parameter          IO_DELAY_GROUP = "adc_if_delay_group",
  parameter          REFCLK_FREQUENCY = 200
) (

  // device-interface

  input                  clk_in_p,
  input                  clk_in_n,
  input                  fclk_p,
  input                  fclk_n,
  input   [ 7:0]         data_in_p,
  input   [ 7:0]         data_in_n,

  input                  adc_rst,

  input   [ 1:0]         resolution,
  input   [ 2:0]         mode,
  input                  precision,
  input                  lvds16,
  input   [ 7:0]         polarity_mask_s,

  // lane pattern checker (IDELAY calibration)

  input   [15:0]         chk_pattern,
  output  [ 7:0]         chk_err,

  // data path interface

  output                 adc_clk,      // Regional clock (BUFR) - for local IO logic only
  output                 adc_clk_g,    // Global clock (BUFG) - for BRAM/fabric logic
  output                 adc_valid,
  output    [127:0]      adc_data,

  // delay control signals
  input                                     up_clk,
  input       [NUM_LANES-1:0]               up_dld,
  input       [(DRP_WIDTH*NUM_LANES)-1:0]   up_dwdata,
  output      [(DRP_WIDTH*NUM_LANES)-1:0]   up_drdata,
  input                                     delay_clk,
  input                                     delay_rst,
  output                                    delay_locked
);

  wire [15:0]  sample_assembly_out [0:7];
  wire [ 7:0]  serdes_data [0:7];
  wire         adc_clk_in_fast;
  wire [15:0]  data_out [0:7];
  wire         adc_clk_div;      // Regional clock from BUFR
  wire         adc_clk_global;   // Global clock from BUFG
  wire [ 7:0]  frame_data;
  wire         clk_in_s;
  wire [ 7:0]  data_en;
  wire [ 8:0]  data_s0;
  wire [ 8:0]  data_s1;
  wire [ 8:0]  data_s2;
  wire [ 8:0]  data_s3;
  wire [ 8:0]  data_s4;
  wire [ 8:0]  data_s5;
  wire [ 8:0]  data_s6;
  wire [ 8:0]  data_s7;

  reg  [127:0] wr_data14_reg;
  reg          wr_en14_reg;
  reg          wr_en8_reg;
  reg  [127:0] wr_data_int;
  reg  [127:0] wr_data_reg;
  reg          wr_en_reg;

  // lvds16 (16-bit LVDS output) overrides resolution
  // 8-bit and dual 8-bit LVDS output
  wire res_8bit   = !lvds16 && (resolution[1] == 1'b0);
  wire res_8b     = !lvds16 && (resolution == 2'b00);
  wire res_dual8  = !lvds16 && (resolution == 2'b01);
  // 12/14/16-bit precision mode: only the A lanes carry data
  wire res_prec16 = precision && (lvds16 || resolution[1]);
  // 12/14/16-bit high speed modes: A and B lanes carry data
  wire res_hs16   = lvds16 ? !precision :
                    ((resolution == 2'b10) || ((resolution == 2'b11) && !precision));

  assign adc_valid   = res_8bit ? wr_en8_reg  : res_prec16 ? (wr_en14_reg && data_en[0]) : wr_en_reg;
  assign adc_data    = res_prec16 ? wr_data14_reg : wr_data_reg;
  assign adc_clk     = adc_clk_div;     // Regional clock for IO-local logic
  assign adc_clk_g   = adc_clk_global;  // Global clock for BRAM/fabric

  IBUFDS i_clk_in_ibuf(
    .I (clk_in_p),
    .IB(clk_in_n),
    .O(clk_in_s));

  BUFIO i_clk_buf(
    .I(clk_in_s),
    .O(adc_clk_in_fast));

  // Regional clock buffer - drives ISERDES and local IO logic
  // Limited to resources within the same clock region
  BUFR #(
    .BUFR_DIVIDE("4")
  ) i_div_clk_buf (
    .CLR(1'b0),
    .CE(1'b1),
    .I(clk_in_s),
    .O(adc_clk_div));

  // Global clock buffer - drives BRAM and fabric logic anywhere on chip
  // Converts regional BUFR clock to global routing network
  BUFG i_global_clk_buf (
    .I(adc_clk_div),
    .O(adc_clk_global));

  ad_serdes_in #(
    .FPGA_TECHNOLOGY (FPGA_TECHNOLOGY),
    .IODELAY_GROUP (IO_DELAY_GROUP),
    .IODELAY_CTRL (IODELAY_CTRL),
    .DATA_WIDTH (NUM_LANES),
    .DRP_WIDTH (DRP_WIDTH),
    .SERDES_FACTOR (8),
    .DDR_OR_SDR_N (1),
    .CMOS_LVDS_N (0)
  ) ad_serdes_data_inst (
    .rst (adc_rst),
    .clk (adc_clk_in_fast),
    .div_clk (adc_clk_div),
    .data_s0 (data_s0),
    .data_s1 (data_s1),
    .data_s2 (data_s2),
    .data_s3 (data_s3),
    .data_s4 (data_s4),
    .data_s5 (data_s5),
    .data_s6 (data_s6),
    .data_s7 (data_s7),
    .data_in_p ({fclk_p, data_in_p}),
    .data_in_n ({fclk_n, data_in_n}),
    .up_clk (up_clk),
    .up_dld (up_dld),
    .up_dwdata (up_dwdata),
    .up_drdata (up_drdata),
    .delay_clk (delay_clk),
    .delay_rst (delay_rst),
    .delay_locked (delay_locked));

  assign {frame_data[7],serdes_data[7][7],serdes_data[6][7],serdes_data[5][7],serdes_data[4][7],serdes_data[3][7],serdes_data[2][7],serdes_data[1][7],serdes_data[0][7]} = data_s0;  //latest bit received
  assign {frame_data[6],serdes_data[7][6],serdes_data[6][6],serdes_data[5][6],serdes_data[4][6],serdes_data[3][6],serdes_data[2][6],serdes_data[1][6],serdes_data[0][6]} = data_s1;  //
  assign {frame_data[5],serdes_data[7][5],serdes_data[6][5],serdes_data[5][5],serdes_data[4][5],serdes_data[3][5],serdes_data[2][5],serdes_data[1][5],serdes_data[0][5]} = data_s2;  //
  assign {frame_data[4],serdes_data[7][4],serdes_data[6][4],serdes_data[5][4],serdes_data[4][4],serdes_data[3][4],serdes_data[2][4],serdes_data[1][4],serdes_data[0][4]} = data_s3;  //
  assign {frame_data[3],serdes_data[7][3],serdes_data[6][3],serdes_data[5][3],serdes_data[4][3],serdes_data[3][3],serdes_data[2][3],serdes_data[1][3],serdes_data[0][3]} = data_s4;  //
  assign {frame_data[2],serdes_data[7][2],serdes_data[6][2],serdes_data[5][2],serdes_data[4][2],serdes_data[3][2],serdes_data[2][2],serdes_data[1][2],serdes_data[0][2]} = data_s5;  //
  assign {frame_data[1],serdes_data[7][1],serdes_data[6][1],serdes_data[5][1],serdes_data[4][1],serdes_data[3][1],serdes_data[2][1],serdes_data[1][1],serdes_data[0][1]} = data_s6;  //
  assign {frame_data[0],serdes_data[7][0],serdes_data[6][0],serdes_data[5][0],serdes_data[4][0],serdes_data[3][0],serdes_data[2][0],serdes_data[1][0],serdes_data[0][0]} = data_s7;  // oldest bit received

  generate
    genvar i;
      for (i = 0; i < NUM_LANES-1; i=i+1) begin: sample_assembly_lanes
        sample_assembly sample_assembly_inst (
          .clk (adc_clk_div),
          .frame (frame_data),
          .data_in (serdes_data[i]),
          .resolution (resolution),
          .lvds16 (lvds16),
          .data_en (data_en[i]),
          .data_out (sample_assembly_out[i]));
      end
  endgenerate

  //==========================================================================
  // Arrange samples in capture format
  //==========================================================================

  assign data_out[0] = {16{polarity_mask_s[0]}}^sample_assembly_out[0];
  assign data_out[1] = {16{polarity_mask_s[1]}}^sample_assembly_out[1];
  assign data_out[2] = {16{polarity_mask_s[2]}}^sample_assembly_out[2];
  assign data_out[3] = {16{polarity_mask_s[3]}}^sample_assembly_out[3];
  assign data_out[4] = {16{polarity_mask_s[4]}}^sample_assembly_out[4];
  assign data_out[5] = {16{polarity_mask_s[5]}}^sample_assembly_out[5];
  assign data_out[6] = {16{polarity_mask_s[6]}}^sample_assembly_out[6];
  assign data_out[7] = {16{polarity_mask_s[7]}}^sample_assembly_out[7];

  //==========================================================================
  // Lane pattern checker, used by the IDELAY calibration
  // With the ADC in single custom pattern mode every assembled lane word
  // equals chk_pattern. A lane is flagged when a word differs from it, or
  // when no word was assembled for 255 clock cycles (frame not detected).
  //==========================================================================

  generate
    genvar j;
    for (j = 0; j < NUM_LANES-1; j=j+1) begin: lane_checker
      reg [7:0] chk_timeout = 8'd0;
      reg       chk_err_int = 1'b0;

      always @(posedge adc_clk_div) begin
        if (data_en[j] == 1'b1) begin
          chk_timeout <= 8'd0;
          chk_err_int <= (data_out[j] != chk_pattern) ? 1'b1 : 1'b0;
        end else if (chk_timeout == 8'hff) begin
          chk_err_int <= 1'b1;
        end else begin
          chk_timeout <= chk_timeout + 1'b1;
        end
      end

      assign chk_err[j] = chk_err_int;
    end
  endgenerate

  always @(posedge adc_clk_div) begin
    if(res_prec16 && (mode == 3'b100)) begin                      // 12/14/16-bit precision, single lane quad channel
      wr_data_int <= {data_out[6], data_out[4], data_out[2], data_out[0], 64'b0};
    end else if(res_hs16 && (mode == 3'b100)) begin               // 12/14/16-bit HS quad channel
      wr_data_int <= {data_out[7], data_out[5], data_out[3], data_out[1],
                      data_out[6], data_out[4], data_out[2], data_out[0]};
    end else if(res_hs16 && (mode == 3'b010)) begin               // 12/14/16-bit HS dual channel
      wr_data_int <= {data_out[7], data_out[3], data_out[6], data_out[2],
                      data_out[5], data_out[1], data_out[4], data_out[0]};
    end else if(res_hs16 && (mode == 3'b001)) begin               // 12/14/16-bit HS single channel
      wr_data_int <= {data_out[7], data_out[6], data_out[5], data_out[4],
                      data_out[3], data_out[2], data_out[1], data_out[0]};
    end else if(res_dual8 && (mode == 3'b100)) begin  //  dual 8-bit quad channel
      wr_data_int <= {data_out[6][ 7:0], data_out[7][ 7:0], data_out[4][ 7:0], data_out[5][ 7:0], data_out[2][ 7:0], data_out[3][ 7:0], data_out[0][ 7:0], data_out[1][ 7:0],
                      data_out[6][15:8], data_out[7][15:8], data_out[4][15:8], data_out[5][15:8], data_out[2][15:8], data_out[3][15:8], data_out[0][15:8], data_out[1][15:8]};
    end else if(res_8b && (mode == 3'b100)) begin  //  8-bit quad channel
      wr_data_int <= {data_out[7][ 7:0], data_out[5][ 7:0],	data_out[3][ 7:0], data_out[1][ 7:0], data_out[6][ 7:0], data_out[4][ 7:0], data_out[2][ 7:0], data_out[0][ 7:0],
                      data_out[7][15:8], data_out[5][15:8], data_out[3][15:8], data_out[1][15:8], data_out[6][15:8], data_out[4][15:8], data_out[2][15:8], data_out[0][15:8]};
    end else if(res_8b && (mode == 3'b010)) begin  //  8-bit dual channel
      wr_data_int <= {data_out[7][ 7:0], data_out[3][ 7:0], data_out[6][ 7:0], data_out[2][ 7:0], data_out[5][ 7:0], data_out[1][ 7:0], data_out[4][ 7:0], data_out[0][ 7:0],
                      data_out[7][15:8], data_out[3][15:8], data_out[6][15:8], data_out[2][15:8], data_out[5][15:8], data_out[1][15:8], data_out[4][15:8], data_out[0][15:8]};
    end else if(res_8b && (mode == 3'b001)) begin  //  8-bit single channel
      wr_data_int <= {data_out[7][ 7:0], data_out[6][ 7:0], data_out[5][ 7:0], data_out[4][ 7:0],
                      data_out[3][ 7:0], data_out[2][ 7:0], data_out[1][ 7:0], data_out[0][ 7:0],
                      data_out[7][15:8], data_out[6][15:8], data_out[5][15:8], data_out[4][15:8],
                      data_out[3][15:8], data_out[2][15:8], data_out[1][15:8], data_out[0][15:8]};
    end
  end

  always @(posedge adc_clk_div) begin
    if(adc_rst) begin
      wr_en8_reg    <= 1'b0;
      wr_en14_reg   <= 1'b0;
      wr_data14_reg <= 128'b0;
    end else if(data_en[0]) begin
      wr_en8_reg    <= ~wr_en8_reg;
      wr_en14_reg   <= ~wr_en14_reg;
      wr_data14_reg <= {wr_data_int[127:64], wr_data14_reg[127:64]};
    end
  end

  always @(posedge adc_clk_div) begin
    wr_en_reg   <= data_en[0];
    wr_data_reg <= wr_data_int;
  end

endmodule
