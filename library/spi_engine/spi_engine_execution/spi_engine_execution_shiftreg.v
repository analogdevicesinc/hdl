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

module spi_engine_execution_shiftreg #(

  parameter DEFAULT_SPI_CFG = 0,
  parameter DATA_WIDTH = 8,
  parameter NUM_OF_SDIO = 1,
  parameter [1:0] SDI_DELAY = 2'b00,
  parameter ECHO_SCLK = 0,
  parameter DDR_EN = 0,
  parameter FPGA_TECHNOLOGY = 0
) (
  input   clk,
  input   resetn,

  //interconnect interface
  input s_offload_active,

  // spi io
  input   [NUM_OF_SDIO-1:0]  sdi,
  output  [NUM_OF_SDIO-1:0]  sdo_int,
  input                     echo_sclk,

  // spi data
  input   [(DATA_WIDTH)-1:0]              sdo_data,
  input                                   sdo_data_valid,
  output                                  sdo_data_ready,

  output  [(NUM_OF_SDIO * DATA_WIDTH)-1:0] sdi_data,
  output reg                              sdi_data_valid,
  input                                   sdi_data_ready,

  // cfg and status
  input           sdo_enabled,
  input           sdi_enabled,
  input   [15:0]  current_cmd,
  input           exec_cmd,
  input           exec_sdo_lane_cmd,
  input           sdo_idle_state,
  input   [ 7:0]  left_aligned,
  input   [ 7:0]  last_bit_count,
  input   [ 7:0]  ddr_last_bit_count,
  input   [ 7:0]  sdo_lane_mask,

  input           ddr_en,
  input           sdi_negedge,
  input           cpol,

  // timing from main fsm
  output      sdo_io_ready,
  output      echo_last_bit,
  input       transfer_active,
  input       trigger_tx,
  input       trigger_rx,
  input       first_bit,
  input       cs_activate
);

  reg [             7:0] sdi_counter    = 8'b0;
  reg [   SDI_DELAY+1:0] trigger_rx_d   = {(SDI_DELAY+2){1'b0}};
  reg [   SDI_DELAY+1:0] trigger_tx_d   = {(SDI_DELAY+2){1'b0}};
  wire data_sdo_v; //data_sdo_v == existence of valid data
  wire sdo_toshiftreg; //it is using the valid data for shifting in this cycle
  wire last_sdi_bit;
  wire trigger_rx_s;
  wire trigger_tx_s;
  wire trigger_sdi;
  wire trigger_sdo;
  wire index_ready;
  wire sdo_data_ready_int;
  wire data_ready_out;

  // sdo_data_ready_int is active when two conditions are true:
  //   ((!data_ready_out) || (sdo_toshiftreg))
  //      there's room for storing sdo data
  //    AND
  //    (s_offload_active || (exec_cmd & index_ready))
  //      when s_offload_active, it is possible to prefetch
  //      when !s_offload_active, wait for a write instruction and for end of processing lane mask
  assign sdo_data_ready_int = ((!data_ready_out) || (sdo_toshiftreg)) && (s_offload_active || (exec_cmd & index_ready));
  assign sdo_data_ready = sdo_data_ready_int;
  assign sdo_io_ready = data_sdo_v;

  wire [(NUM_OF_SDIO * DATA_WIDTH)-1:0] aligned_sdo_data;
  spi_engine_execution_shiftreg_data_assemble #(
    .DATA_WIDTH(DATA_WIDTH),
    .NUM_OF_SDIO(NUM_OF_SDIO)
  ) sdo_data_assemble (
    .clk              (clk),
    .resetn           (resetn),
    .data             (sdo_data),
    .data_ready       (sdo_data_ready_int),
    .data_valid       (sdo_data_valid),
    .lane_cfg_valid   (exec_sdo_lane_cmd),
    .sdo_lane_mask    (sdo_lane_mask),
    .sdo_idle_state   (sdo_idle_state),
    .left_shift_count (left_aligned),
    .lane_cfg_ready   (index_ready),
    .transfer_active  (transfer_active),
    .trigger_tx       (trigger_tx),
    .first_bit        (first_bit),
    .sdo_enabled      (sdo_enabled),
    .data_assembled   (aligned_sdo_data),
    .word_ready       (data_ready_out),
    .word_ready_aligned (data_sdo_v));

  genvar i, j;
  generate
    for (i = 0; i < NUM_OF_SDIO; i = i + 1) begin: g_sdo_shift_reg
      // Load the SDO parallel data into the SDO shift register.
      reg [(DATA_WIDTH-1):0] data_sdo_shift = 0;
      always @(posedge clk) begin
        if (!sdo_enabled || !exec_cmd) begin
          data_sdo_shift <= {DATA_WIDTH{sdo_idle_state}};
        end else if (transfer_active == 1'b1 && trigger_sdo == 1'b1) begin
          if (first_bit == 1'b1 && trigger_tx == 1'b1) begin
            data_sdo_shift <= sdo_lane_mask[i] ? aligned_sdo_data[i * DATA_WIDTH+:DATA_WIDTH] : {DATA_WIDTH{sdo_idle_state}};
          end else begin
            data_sdo_shift <= {data_sdo_shift[(DATA_WIDTH-2):0], 1'b0};
          end
        end
      end

      assign sdo_int[i] = data_sdo_shift[DATA_WIDTH-1];
    end
  endgenerate

  assign sdo_toshiftreg = (transfer_active && trigger_tx && first_bit && sdo_enabled);

  // In case of an interface with high clock rate (SCLK > 50MHz), the latch of
  // the SDI line can be delayed with 1, 2 or 3 SPI core clock cycle.
  // Taking the fact that in high SCLK frequencies the pre-scaler most likely will
  // be set to 0, to reduce the core clock's speed, this delay will mean that SDI will
  // be latched at one of the next consecutive SCLK edge.
  always @(posedge clk) begin
    trigger_rx_d <= {trigger_rx_d, trigger_rx};
  end
  assign trigger_rx_s = trigger_rx_d[SDI_DELAY+1];

  // trigger_tx is also high while idle or waiting for IO, so it is qualified
  // with transfer_active before feeding the SDI sampling path, which uses it
  // in DDR mode. The qualification is placed before the delay line so the
  // last triggers of a transfer are not lost when SDI_DELAY > 0.
  always @(posedge clk) begin
    trigger_tx_d <= {trigger_tx_d, trigger_tx & transfer_active};
  end
  assign trigger_tx_s = trigger_tx_d[SDI_DELAY+1];
  assign trigger_sdi = trigger_rx_s || (ddr_en && trigger_tx_s);
  assign trigger_sdo = trigger_tx || (ddr_en && trigger_rx);

  // Load the serial data into SDI shift register(s), then link it to the output
  // register of the module
  // NOTE: ECHO_SCLK mode can be used when the SCLK line is looped back to the FPGA
  // through an other level shifter, in order to remove the round-trip timing delays
  // introduced by the level shifters. This can improve the timing significantly
  // on higher SCLK rates. Devices like ad4630 have an echod SCLK, which can be
  // used to latch the MISO lines, improving the overall timing margin of the
  // interface.

  generate
  if (ECHO_SCLK == 1) begin : g_echo_sclk_miso_latch

    wire last_sdi_bit_r;
    wire [(NUM_OF_SDIO * DATA_WIDTH)-1:0] sdi_data_latch;

    wire [7:0] last_target = ddr_en ? ddr_last_bit_count : last_bit_count;

    reg last_sdi_bit_p;
    reg [7:0] sdi_counter_p = 8'b0;

    always @(posedge echo_sclk or posedge cs_activate) begin
      if (cs_activate) begin
        sdi_counter_p  <= 8'b0;
        last_sdi_bit_p <= 1'b0;
      end else begin
        last_sdi_bit_p <= (sdi_counter_p == last_target);
        sdi_counter_p  <= (sdi_counter_p == last_target) ? 8'b0 : sdi_counter_p + 1'b1;
      end
    end

    reg last_sdi_bit_n;
    reg [7:0] sdi_counter_n = 8'b0;

    always @(negedge echo_sclk or posedge cs_activate) begin
      if (cs_activate) begin
        sdi_counter_n  <= 8'b0;
        last_sdi_bit_n <= 1'b0;
      end else begin
        last_sdi_bit_n <= (sdi_counter_n == last_target);
        sdi_counter_n  <= (sdi_counter_n == last_target) ? 8'b0 : sdi_counter_n + 1'b1;
      end
    end

    // The edge that captures the last bit of a word. SDR: the sampling edge
    // (posedge if sdi_negedge=0, negedge if sdi_negedge=1). DDR: the first
    // SCLK edge leaves the idle level (rising if cpol=0, falling if cpol=1)
    // and a word is an even number of edges, so the last edge is the opposite
    // one (falling if cpol=0, rising if cpol=1), whatever the cpha.
    wire last_edge_p = ddr_en ? cpol : !sdi_negedge;

    assign last_sdi_bit_r = last_edge_p ? last_sdi_bit_p : last_sdi_bit_n;

    for (i = 0; i < NUM_OF_SDIO; i = i + 1) begin : g_sdi_shift_reg

      // IDDR captures DDR input at the IOB (OPPOSITE_EDGE mode).
      // When DDR_EN=0, pass raw sdi through.
      wire sdi_cap_p, sdi_cap_n;
      if (DDR_EN) begin : g_iddr
        ad_iddr #(
          .FPGA_TECHNOLOGY (FPGA_TECHNOLOGY)
        ) i_iddr (
          .clk     (echo_sclk),
          .rst     (cs_activate),
          .data_in (sdi[i]),
          .data_p  (sdi_cap_p),
          .data_n  (sdi_cap_n));
      end else begin : g_no_iddr
        assign sdi_cap_p = sdi[i];
        assign sdi_cap_n = sdi[i];
      end

      reg [DATA_WIDTH-1:0] data_shift_sdr_p;
      reg [DATA_WIDTH-1:0] data_shift_ddr_p;
      always @(posedge echo_sclk or posedge cs_activate) begin
        if (cs_activate) begin
          data_shift_sdr_p <= 0;
          data_shift_ddr_p <= 0;
        end else begin
          data_shift_sdr_p <= {data_shift_sdr_p, sdi[i]};
          data_shift_ddr_p <= {data_shift_ddr_p, sdi_cap_p};
        end
      end

      reg [DATA_WIDTH-1:0] data_shift_sdr_n;
      reg [DATA_WIDTH-1:0] data_shift_ddr_n;
      always @(negedge echo_sclk or posedge cs_activate) begin
        if (cs_activate) begin
          data_shift_sdr_n <= 0;
          data_shift_ddr_n <= 0;
        end else begin
          data_shift_sdr_n <= {data_shift_sdr_n, sdi[i]};
          data_shift_ddr_n <= {data_shift_ddr_n, sdi_cap_n};
        end
      end

      if (DDR_EN) begin : g_ddr_il
        wire [DATA_WIDTH/2-1:0] extended_p = {data_shift_ddr_p[DATA_WIDTH/2-2:0], sdi_cap_p};
        wire [DATA_WIDTH/2-1:0] extended_n = {data_shift_ddr_n[DATA_WIDTH/2-2:0], sdi_cap_n};

        // Value of extended_p/n right after the next edge of its clock; used to
        // load the hold registers on the edge that captures the last bit.
        wire [DATA_WIDTH/2-1:0] extended_p_next = {data_shift_ddr_p[DATA_WIDTH/2-3:0], sdi_cap_p, sdi[i]};
        wire [DATA_WIDTH/2-1:0] extended_n_next = {data_shift_ddr_n[DATA_WIDTH/2-3:0], sdi_cap_n, sdi[i]};

        wire [DATA_WIDTH/2-1:0] leading_p_last  = extended_p_next; // last edge is a posedge
        wire [DATA_WIDTH/2-1:0] trailing_p_last = extended_n;
        wire [DATA_WIDTH/2-1:0] leading_n_last  = extended_n_next; // last edge is a negedge
        wire [DATA_WIDTH/2-1:0] trailing_n_last = extended_p;

        wire [DATA_WIDTH-1:0] interleaved_p_last;
        wire [DATA_WIDTH-1:0] interleaved_n_last;
        for (j = 0; j < DATA_WIDTH/2; j = j + 1) begin : g_interleave
          assign interleaved_p_last[j*2]   = leading_p_last[j];
          assign interleaved_p_last[j*2+1] = trailing_p_last[j];
          assign interleaved_n_last[j*2]   = leading_n_last[j];
          assign interleaved_n_last[j*2+1] = trailing_n_last[j];
        end

        // The shift registers keep running while the completed word waits for
        // last_sdi_bit to cross to the clk domain and for sdi_data_ready. Hold
        // the word, loaded on the edge that captures its last bit, until the
        // next word completes. Not reset by cs_activate.
        reg [DATA_WIDTH-1:0] sdi_hold_p = {DATA_WIDTH{1'b0}};
        reg [DATA_WIDTH-1:0] sdi_hold_n = {DATA_WIDTH{1'b0}};

        always @(posedge echo_sclk) begin
          if (last_edge_p && sdi_counter_p == last_target)
            sdi_hold_p <= ddr_en ? interleaved_p_last : {data_shift_sdr_p[DATA_WIDTH-2:0], sdi[i]};
        end

        always @(negedge echo_sclk) begin
          if (!last_edge_p && sdi_counter_n == last_target)
            sdi_hold_n <= ddr_en ? interleaved_n_last : {data_shift_sdr_n[DATA_WIDTH-2:0], sdi[i]};
        end

        assign sdi_data_latch[i*DATA_WIDTH+:DATA_WIDTH] = last_edge_p ? sdi_hold_p : sdi_hold_n;
      end else begin : g_sdr_il
        // The shift registers keep running while the completed word waits for
        // last_sdi_bit to cross to the clk domain (a few clk cycles) and for
        // sdi_data_ready (backpressure). Hold the word in a latch, loaded on
        // the edge that captures its last bit, until the next word completes.
        // The latch is not reset by cs_activate, so a new CS cannot erase a
        // word that was not read yet.
        reg [DATA_WIDTH-1:0] sdi_hold_p = {DATA_WIDTH{1'b0}};
        reg [DATA_WIDTH-1:0] sdi_hold_n = {DATA_WIDTH{1'b0}};

        always @(posedge echo_sclk) begin
          if (!sdi_negedge && sdi_counter_p == last_target)
            sdi_hold_p <= {data_shift_sdr_p[DATA_WIDTH-2:0], sdi[i]};
        end

        always @(negedge echo_sclk) begin
          if (sdi_negedge && sdi_counter_n == last_target)
            sdi_hold_n <= {data_shift_sdr_n[DATA_WIDTH-2:0], sdi[i]};
        end

        assign sdi_data_latch[i*DATA_WIDTH+:DATA_WIDTH] = sdi_negedge ? sdi_hold_n : sdi_hold_p;
      end

    end

    // Synchronize last_sdi_bit to SPI clock domain

    reg [3:0] last_sdi_bit_m = 4'b0;
    always @(posedge clk) begin
      if (cs_activate) begin
        last_sdi_bit_m <= 4'b0;
      end else begin
        last_sdi_bit_m <= {last_sdi_bit_m, last_sdi_bit};
      end
    end

    assign sdi_data = sdi_data_latch;
    assign last_sdi_bit = last_sdi_bit_r;
    assign echo_last_bit = !last_sdi_bit_m[3] && last_sdi_bit_m[2];

    always @(posedge clk) begin
      if (sdi_enabled == 1'b1 && echo_last_bit) begin
        sdi_data_valid <= 1'b1;
      end else if (sdi_data_ready == 1'b1) begin
        sdi_data_valid <= 1'b0;
      end
    end

  end /* g_echo_sclk_miso_latch */
  else
  begin : g_sclk_miso_latch

    for (i=0; i<NUM_OF_SDIO; i=i+1) begin: g_sdi_shift_reg

      reg [DATA_WIDTH-1:0] data_sdi_shift;

      always @(posedge clk) begin
        if (cs_activate) begin
          data_sdi_shift <= 0;
        end else begin
          if (trigger_sdi == 1'b1) begin
            data_sdi_shift <= {data_sdi_shift, sdi[i]};
          end
        end
      end

      assign sdi_data[i*DATA_WIDTH+:DATA_WIDTH] = data_sdi_shift;

    end

    assign last_sdi_bit = (sdi_counter == last_bit_count);
    always @(posedge clk) begin
      if (resetn == 1'b0) begin
        sdi_counter <= 8'b0;
      end else begin
        if (trigger_sdi == 1'b1) begin
          sdi_counter <= last_sdi_bit ? 8'b0 : sdi_counter + 1'b1;
        end
      end
    end

    always @(posedge clk) begin
      if (resetn == 1'b0)
        sdi_data_valid <= 1'b0;
      else if (sdi_enabled == 1'b1 && last_sdi_bit == 1'b1 && trigger_sdi == 1'b1)
        sdi_data_valid <= 1'b1;
      else if (sdi_data_ready == 1'b1)
        sdi_data_valid <= 1'b0;
    end

  end /* g_sclk_miso_latch */
  endgenerate

endmodule
