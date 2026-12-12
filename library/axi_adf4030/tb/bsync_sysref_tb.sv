// ***************************************************************************
// ***************************************************************************
// Copyright (C) 2026 Analog Devices, Inc. All rights reserved.
// SPDX short identifier: ADIBSD
// ***************************************************************************
// ***************************************************************************

`timescale 1ns/1ps

/*
 * bsync_generator drives the JESD204 LMFC logic three ways:
 *   ref   - the pad BSYNC, sampled where the AION samples it
 *   raw   - the same BSYNC arriving through fabric on a device_clk edge, with
 *           jitter: the received-BSYNC SYSREF of SYSREF_REGEN = 0
 *   regen - bsync_sysref, SYSREF_REGEN = 1
 * regen must see no alignment error and the same SYSREF edges as ref; raw is
 * expected to flag errors, which shows the testbench reproduces the problem.
 */
module bsync_sysref_tb #(
  // 0: Xilinx IDDRE1/ODDRE1 stubs; above 100: the Intel I/O register
  parameter FPGA_TECHNOLOGY = 0
);

  localparam real CLK_PERIOD = 3.2;   // 312.5 MHz device_clk
  localparam int  RATIO = 16;         // BSYNC half period in device clocks
  localparam int  PERIODS = 300;
  localparam real PAD_PHASE = 3.2;    // pad edge in the middle of a device_clk cycle
  localparam real FABRIC_DELAY = 1.6; // moves the fabric copy onto a device_clk edge
  localparam real JITTER = 0.05;

  logic clk = 1'b0;
  logic rstn = 1'b0;
  logic lmfc_reset = 1'b1;
  logic bsync_pad = 1'b0;
  logic bsync_fabric = 1'b0;

  always #(CLK_PERIOD / 2) clk = ~clk;

  initial begin
    #(PAD_PHASE);
    forever begin
      bsync_pad = 1'b1;
      #(RATIO * CLK_PERIOD);
      bsync_pad = 1'b0;
      #(RATIO * CLK_PERIOD);
    end
  end

  always @(bsync_pad) begin
    automatic logic v = bsync_pad;
    automatic real j = JITTER * (($urandom_range(0, 2000) / 1000.0) - 1.0);
    bsync_fabric <= #(FABRIC_DELAY + j) v;
  end

  logic bsync_ready, bsync_alignment_error, bsync_captured, bsync_event;
  logic bsync_out, bsync_sysref;
  logic [4:0] bsync_delay;
  logic [15:0] bsync_ratio;
  logic [2:0] bsync_state;

  bsync_generator #(
    .FPGA_TECHNOLOGY (FPGA_TECHNOLOGY)
  ) i_bsync_gen (
    .clk                    (clk),
    .rstn                   (rstn),
    .direction              (1'b1),
    .bsync_in               (bsync_pad),
    .disable_internal_bsync (1'b0),
    .enable_misalign_check  (1'b1),
    .bsync_ready            (bsync_ready),
    .bsync_delay            (bsync_delay),
    .bsync_ratio            (bsync_ratio),
    .bsync_alignment_error  (bsync_alignment_error),
    .bsync_captured         (bsync_captured),
    .bsync_state            (bsync_state),
    .bsync_event            (bsync_event),
    .bsync_out              (bsync_out),
    .bsync_sysref           (bsync_sysref));

  logic [2:0] sysref_in;
  logic [2:0] sysref_edge;
  logic [2:0] align_err;

  assign sysref_in = {bsync_sysref, bsync_fabric, bsync_pad};

  genvar g;
  generate
    for (g = 0; g < 3; g = g + 1) begin : lmfc
      jesd204_lmfc #(
        .LINK_MODE (2),
        .DATA_PATH_WIDTH (8)
      ) i_lmfc (
        .clk                       (clk),
        .reset                     (lmfc_reset),
        .sysref                    (sysref_in[g]),
        .cfg_octets_per_multiframe (10'd255),
        .cfg_beats_per_multiframe  (8'd31),
        .cfg_lmfc_offset           (8'd0),
        .cfg_sysref_oneshot        (1'b0),
        .cfg_sysref_disable        (1'b0),
        .lmfc_edge                 (),
        .lmfc_clk                  (),
        .lmfc_counter              (),
        .lmc_edge                  (),
        .lmc_quarter_edge          (),
        .eoemb                     (),
        .sysref_edge               (sysref_edge[g]),
        .sysref_alignment_error    (align_err[g]));
    end
  endgenerate

  int ref_edges = 0, regen_edges = 0, mismatches = 0;
  int err_raw = 0, err_regen = 0;
  bit checking = 1'b0;

  always @(posedge clk) begin
    if (checking) begin
      ref_edges   += sysref_edge[0];
      regen_edges += sysref_edge[2];
      mismatches  += (sysref_edge[0] != sysref_edge[2]);
      err_raw     += align_err[1];
      err_regen   += align_err[2];
    end
  end

  initial begin
    repeat (8) @(posedge clk);
    rstn = 1'b1;
    wait (bsync_state == 3'd3);
    lmfc_reset = 1'b0;
    // Let every LMFC lock to its first SYSREF before counting.
    repeat (4 * 2 * RATIO) @(posedge clk);
    checking = 1'b1;
    repeat (PERIODS * 2 * RATIO) @(posedge clk);
    checking = 1'b0;

    $display("ref SYSREF edges %0d, regen %0d, cycles where they differ %0d",
             ref_edges, regen_edges, mismatches);
    $display("alignment errors: raw %0d, regen %0d; AION misalignment %0b, bsync_delay %0d",
             err_raw, err_regen, bsync_alignment_error, bsync_delay);
    if (err_regen == 0 && mismatches == 0 && regen_edges >= PERIODS - 1 && err_raw > 0 &&
        !bsync_alignment_error)
      $display("PASS");
    else
      $display("FAIL");
    $finish;
  end

endmodule
