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

// single channel dds (dual tone)
module ad_dds #(

  parameter DISABLE = 0,
  // range 8-24
  parameter DDS_DW = 16,
  // range 8-32
  parameter PHASE_DW = 16,
  // set 1 for CORDIC or 2 for Polynomial
  parameter DDS_TYPE = 1,
  // range 8-24
  parameter CORDIC_DW = 16,
  // range 8-24 (make sure CORDIC_PHASE_DW < CORDIC_DW)
  parameter CORDIC_PHASE_DW = 16,
  // the clock radtio between the device clock(sample rate) and the dac_core clock
  // 2^N, 1<N<6
  parameter CLK_RATIO = 1
) (

  // interface

  input                               clk,
  input                               dac_dds_format,
  input                               dac_data_sync,
  input                               dac_valid,
  input       [                15:0]  tone_1_scale,
  input       [                15:0]  tone_2_scale,
  input       [        PHASE_DW-1:0]  tone_1_init_offset,
  input       [        PHASE_DW-1:0]  tone_2_init_offset,
  input       [        PHASE_DW-1:0]  tone_1_freq_word,
  input       [        PHASE_DW-1:0]  tone_2_freq_word,
  output      [DDS_DW*CLK_RATIO-1:0]  dac_dds_data
);

  wire [DDS_DW*CLK_RATIO-1:0] dac_dds_data_s;

  reg                         dac_data_sync_m = 1'd0;

  (* shreg_extract = "no" *)
  reg [DDS_DW*CLK_RATIO-1:0]  dac_dds_data_int;

  always @(posedge clk) begin
    dac_dds_data_int <= dac_dds_data_s;
  end

  assign dac_dds_data = dac_dds_data_int;

  genvar i;
  generate

    if (DISABLE == 1) begin
      assign dac_dds_data_s = {(DDS_DW*CLK_RATIO){1'b0}};
    end else begin

      // enable dds

      // Phase registers - initialize to 0 to avoid X in simulation
      // Note: These are arrays indexed [1:CLK_RATIO], initialized via initial block
      reg  [PHASE_DW-1:0]  dac_dds_phase_0[1:CLK_RATIO];
      reg  [PHASE_DW-1:0]  dac_dds_phase_1[1:CLK_RATIO];
      reg  [PHASE_DW-1:0]  dac_dds_phase_0_m[1:CLK_RATIO];
      reg  [PHASE_DW-1:0]  dac_dds_phase_1_m[1:CLK_RATIO];
      reg  [PHASE_DW-1:0]  dac_dds_incr_0 = 'd0;
      reg  [PHASE_DW-1:0]  dac_dds_incr_1 = 'd0;
      (* shreg_extract = "no" *)
      reg  [CLK_RATIO :1]  sync_min_pulse_m = 'd0;
      wire                 sync_min_pulse_s;

      // Initialize phase array registers to avoid X in simulation
      integer init_idx;
      initial begin
        for (init_idx = 1; init_idx <= CLK_RATIO; init_idx = init_idx + 1) begin
          dac_dds_phase_0[init_idx] = 'd0;
          dac_dds_phase_1[init_idx] = 'd0;
          dac_dds_phase_0_m[init_idx] = 'd0;
          dac_dds_phase_1_m[init_idx] = 'd0;
        end
      end

      // For scenarios where the synchronization signal comes from an external
      // source and it is high for a longer period of time, the phase
      // accumulator stages must be reset, in order to avoid a noise like
      // signal caused by sending all the summed outputs of each DDS stage.
      // There is a minimum synchronization pulse width of n clock cycles,
      // that is required to synchronize all phase accumulator stages.
      // Where n is equal to the CLK_RATIO.
      assign sync_min_pulse_s = (dac_data_sync_m & !dac_data_sync) |
                                (sync_min_pulse_m[1] & !sync_min_pulse_m[CLK_RATIO]);

      always @(posedge clk) begin
        dac_data_sync_m <= dac_data_sync;
        sync_min_pulse_m[1] <= sync_min_pulse_s;
      end

      for (i=1; i < CLK_RATIO; i=i+1) begin: sync_delay
        always @(posedge clk) begin
          sync_min_pulse_m[i+1] <= sync_min_pulse_m[i];
        end
      end

      localparam [PHASE_DW-1:0] CLK_RATIO_P = CLK_RATIO;

      always @(posedge clk) begin
        dac_dds_incr_0 <= tone_1_freq_word * CLK_RATIO_P;
        dac_dds_incr_1 <= tone_2_freq_word * CLK_RATIO_P;
      end

      // PHASE_DW > 24: the upper half adds the registered carry, one cycle late

      localparam ACC_L_DW = (PHASE_DW > 24) ? PHASE_DW/2 : PHASE_DW;
      localparam ACC_U_DW = PHASE_DW - ACC_L_DW;
      localparam ACC_U_W = (ACC_U_DW > 0) ? ACC_U_DW : 1;

      reg  [ ACC_U_W-1:0]  acc_init_0_d = 'd0;
      reg  [ ACC_U_W-1:0]  acc_init_1_d = 'd0;
      reg  [ ACC_U_W-1:0]  acc_freq_0_d = 'd0;
      reg  [ ACC_U_W-1:0]  acc_freq_1_d = 'd0;
      reg  [ ACC_U_W-1:0]  acc_incr_0_d = 'd0;
      reg  [ ACC_U_W-1:0]  acc_incr_1_d = 'd0;

      if (ACC_U_DW > 0) begin: acc_split_d
        always @(posedge clk) begin
          acc_init_0_d <= tone_1_init_offset[PHASE_DW-1:ACC_L_DW];
          acc_init_1_d <= tone_2_init_offset[PHASE_DW-1:ACC_L_DW];
          acc_freq_0_d <= tone_1_freq_word[PHASE_DW-1:ACC_L_DW];
          acc_freq_1_d <= tone_2_freq_word[PHASE_DW-1:ACC_L_DW];
          acc_incr_0_d <= dac_dds_incr_0[PHASE_DW-1:ACC_L_DW];
          acc_incr_1_d <= dac_dds_incr_1[PHASE_DW-1:ACC_L_DW];
        end
      end

      // phase accumulator
      for (i=1; i <= CLK_RATIO; i=i+1) begin: dds_phase

        (* keep = "true", dont_merge *)
        reg                 pulse_l = 1'd0;

        always @(posedge clk) begin
          pulse_l <= sync_min_pulse_s;
        end

        wire [PHASE_DW-1:0] phase_0_a_s;
        wire [PHASE_DW-1:0] phase_1_a_s;
        wire [PHASE_DW-1:0] phase_0_b_s;
        wire [PHASE_DW-1:0] phase_1_b_s;

        if (i == 1) begin: lane_first
          assign phase_0_a_s = pulse_l ? tone_1_init_offset : dac_dds_phase_0[i];
          assign phase_1_a_s = pulse_l ? tone_2_init_offset : dac_dds_phase_1[i];
          assign phase_0_b_s = pulse_l ? {PHASE_DW{1'b0}} : dac_dds_incr_0;
          assign phase_1_b_s = pulse_l ? {PHASE_DW{1'b0}} : dac_dds_incr_1;
        end else begin: lane_next
          assign phase_0_a_s = pulse_l ? dac_dds_phase_0[i-1] : dac_dds_phase_0[i];
          assign phase_1_a_s = pulse_l ? dac_dds_phase_1[i-1] : dac_dds_phase_1[i];
          assign phase_0_b_s = pulse_l ? tone_1_freq_word : dac_dds_incr_0;
          assign phase_1_b_s = pulse_l ? tone_2_freq_word : dac_dds_incr_1;
        end

        wire [PHASE_DW-1:0] phase_0_m_s;
        wire [PHASE_DW-1:0] phase_1_m_s;

        if (ACC_U_DW == 0) begin: acc_full

          always @(posedge clk) begin
            if (dac_data_sync == 1'b1) begin
              dac_dds_phase_0[i] <= 'd0;
              dac_dds_phase_1[i] <= 'd0;
            end else if (pulse_l == 1'b1 || dac_valid == 1'b1) begin
              dac_dds_phase_0[i] <= phase_0_a_s + phase_0_b_s;
              dac_dds_phase_1[i] <= phase_1_a_s + phase_1_b_s;
            end

            if (dac_data_sync == 1'b1 || pulse_l) begin
              dac_dds_phase_0_m[i] <= 'd0;
              dac_dds_phase_1_m[i] <= 'd0;
            end else begin
              dac_dds_phase_0_m[i] <= dac_dds_phase_0[i];
              dac_dds_phase_1_m[i] <= dac_dds_phase_1[i];
            end
          end

          assign phase_0_m_s = dac_dds_phase_0_m[i];
          assign phase_1_m_s = dac_dds_phase_1_m[i];

        end else begin: acc_split

          reg                 carry_0 = 1'd0;
          reg                 carry_1 = 1'd0;
          (* keep = "true", dont_merge *)
          reg                 acc_sync_d = 1'd0;
          (* keep = "true", dont_merge *)
          reg                 acc_valid_d = 1'd0;
          (* keep = "true", dont_merge *)
          reg                 acc_pulse_d = 1'd0;
          (* keep = "true", dont_merge *)
          reg                 acc_zero_d = 1'd0;
          wire [ACC_L_DW  :0] sum_0_l_s;
          wire [ACC_L_DW  :0] sum_1_l_s;
          wire [ACC_U_DW-1:0] phase_0_ua_s;
          wire [ACC_U_DW-1:0] phase_1_ua_s;
          wire [ACC_U_DW-1:0] phase_0_ub_s;
          wire [ACC_U_DW-1:0] phase_1_ub_s;

          assign sum_0_l_s = {1'b0, phase_0_a_s[ACC_L_DW-1:0]} + {1'b0, phase_0_b_s[ACC_L_DW-1:0]};
          assign sum_1_l_s = {1'b0, phase_1_a_s[ACC_L_DW-1:0]} + {1'b0, phase_1_b_s[ACC_L_DW-1:0]};

          if (i == 1) begin: lane_first_u
            assign phase_0_ua_s = acc_pulse_d ? acc_init_0_d : dac_dds_phase_0[i][PHASE_DW-1:ACC_L_DW];
            assign phase_1_ua_s = acc_pulse_d ? acc_init_1_d : dac_dds_phase_1[i][PHASE_DW-1:ACC_L_DW];
            assign phase_0_ub_s = acc_pulse_d ? {ACC_U_DW{1'b0}} : acc_incr_0_d;
            assign phase_1_ub_s = acc_pulse_d ? {ACC_U_DW{1'b0}} : acc_incr_1_d;
          end else begin: lane_next_u
            assign phase_0_ua_s = acc_pulse_d ? dac_dds_phase_0[i-1][PHASE_DW-1:ACC_L_DW] :
                                                dac_dds_phase_0[i][PHASE_DW-1:ACC_L_DW];
            assign phase_1_ua_s = acc_pulse_d ? dac_dds_phase_1[i-1][PHASE_DW-1:ACC_L_DW] :
                                                dac_dds_phase_1[i][PHASE_DW-1:ACC_L_DW];
            assign phase_0_ub_s = acc_pulse_d ? acc_freq_0_d : acc_incr_0_d;
            assign phase_1_ub_s = acc_pulse_d ? acc_freq_1_d : acc_incr_1_d;
          end

          always @(posedge clk) begin
            acc_sync_d <= dac_data_sync;
            acc_valid_d <= dac_valid;
            acc_pulse_d <= pulse_l;
            acc_zero_d <= dac_data_sync | pulse_l;
            carry_0 <= sum_0_l_s[ACC_L_DW];
            carry_1 <= sum_1_l_s[ACC_L_DW];

            if (dac_data_sync == 1'b1) begin
              dac_dds_phase_0[i][ACC_L_DW-1:0] <= 'd0;
              dac_dds_phase_1[i][ACC_L_DW-1:0] <= 'd0;
            end else if (pulse_l == 1'b1 || dac_valid == 1'b1) begin
              dac_dds_phase_0[i][ACC_L_DW-1:0] <= sum_0_l_s[ACC_L_DW-1:0];
              dac_dds_phase_1[i][ACC_L_DW-1:0] <= sum_1_l_s[ACC_L_DW-1:0];
            end

            if (acc_sync_d == 1'b1) begin
              dac_dds_phase_0[i][PHASE_DW-1:ACC_L_DW] <= 'd0;
              dac_dds_phase_1[i][PHASE_DW-1:ACC_L_DW] <= 'd0;
            end else if (acc_pulse_d == 1'b1 || acc_valid_d == 1'b1) begin
              dac_dds_phase_0[i][PHASE_DW-1:ACC_L_DW] <= phase_0_ua_s + phase_0_ub_s + {{(ACC_U_DW-1){1'b0}}, carry_0};
              dac_dds_phase_1[i][PHASE_DW-1:ACC_L_DW] <= phase_1_ua_s + phase_1_ub_s + {{(ACC_U_DW-1){1'b0}}, carry_1};
            end

            if (dac_data_sync == 1'b1 || pulse_l) begin
              dac_dds_phase_0_m[i][ACC_L_DW-1:0] <= 'd0;
              dac_dds_phase_1_m[i][ACC_L_DW-1:0] <= 'd0;
            end else begin
              dac_dds_phase_0_m[i][ACC_L_DW-1:0] <= dac_dds_phase_0[i][ACC_L_DW-1:0];
              dac_dds_phase_1_m[i][ACC_L_DW-1:0] <= dac_dds_phase_1[i][ACC_L_DW-1:0];
            end
          end

          assign phase_0_m_s = {(acc_zero_d ? {ACC_U_DW{1'b0}} : dac_dds_phase_0[i][PHASE_DW-1:ACC_L_DW]),
                                dac_dds_phase_0_m[i][ACC_L_DW-1:0]};
          assign phase_1_m_s = {(acc_zero_d ? {ACC_U_DW{1'b0}} : dac_dds_phase_1[i][PHASE_DW-1:ACC_L_DW]),
                                dac_dds_phase_1_m[i][ACC_L_DW-1:0]};
        end

        // phase to amplitude convertor
        ad_dds_2 #(
          .DDS_DW (DDS_DW),
          .PHASE_DW (PHASE_DW),
          .DDS_TYPE (DDS_TYPE),
          .CORDIC_DW (CORDIC_DW),
          .CORDIC_PHASE_DW (CORDIC_PHASE_DW)
        ) i_dds_2 (
          .clk (clk),
          .dds_format (dac_dds_format),
          .dds_phase_0 (phase_0_m_s),
          .dds_scale_0 (tone_1_scale),
          .dds_phase_1 (phase_1_m_s),
          .dds_scale_1 (tone_2_scale),
          .dds_data (dac_dds_data_s[(DDS_DW*i)-1:DDS_DW*(i-1)]));
      end
    end
  endgenerate

endmodule
