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

// util_adxcvr_drp_arb against the arbitration block it was factored out of.
//
// Part 1 (QUEUE_REQUESTS = 0): the module and a verbatim copy of the original
// util_adxcvr_xch always-block see the same random, overlapping enable pulses
// from the three requesters and the same DRP ready latencies; every output is
// compared on every clock.
//
// Part 2 (QUEUE_REQUESTS = 1): the same random traffic, but each requester
// only waits for its own ready. Every request must complete exactly once with
// the read data of its own address, in spite of the concurrent requesters.

module util_adxcvr_drp_arb_tb;
  parameter VCD_FILE = "util_adxcvr_drp_arb_tb.vcd";

  `define TIMEOUT 5000000
  `include "../../../common/tb/tb_base.v"

  wire up_rstn = ~reset;
  wire up_clk = clk;

  // ---------------------------------------------------------------------
  // part 1: lockstep against the original block
  // ---------------------------------------------------------------------

  reg         up_es_enb = 1'b0;
  reg  [11:0] up_es_addr = 12'd0;
  reg         up_es_wr = 1'b0;
  reg  [15:0] up_es_wdata = 16'd0;
  reg         up_rx_enb = 1'b0;
  reg  [11:0] up_rx_addr = 12'd0;
  reg         up_rx_wr = 1'b0;
  reg  [15:0] up_rx_wdata = 16'd0;
  reg         up_tx_enb = 1'b0;
  reg  [11:0] up_tx_addr = 12'd0;
  reg         up_tx_wr = 1'b0;
  reg  [15:0] up_tx_wdata = 16'd0;

  // DRP model shared by both copies: ready after a random latency, read data
  // derived from the address.

  reg  [15:0] up_rdata_s = 16'd0;
  reg         up_ready_s = 1'b0;
  reg  [ 3:0] drp_wait = 4'd0;
  reg         drp_busy = 1'b0;
  reg  [11:0] drp_addr = 12'd0;

  wire        dut_enb;
  wire [11:0] dut_addr;
  wire        dut_wr;
  wire [15:0] dut_wdata;
  wire [15:0] dut_es_rdata;
  wire        dut_es_ready;
  wire [15:0] dut_rx_rdata;
  wire        dut_rx_ready;
  wire [15:0] dut_tx_rdata;
  wire        dut_tx_ready;

  always @(posedge up_clk) begin
    up_ready_s <= 1'b0;
    up_rdata_s <= $random;
    if (drp_busy == 1'b1) begin
      if (drp_wait == 4'd0) begin
        up_ready_s <= 1'b1;
        up_rdata_s <= {4'ha, drp_addr} ^ 16'h5a5a;
        drp_busy <= 1'b0;
      end else begin
        drp_wait <= drp_wait - 1'b1;
      end
    end else if (dut_enb == 1'b1) begin
      drp_busy <= 1'b1;
      drp_addr <= dut_addr;
      drp_wait <= $random & 4'h7;
    end
  end

  util_adxcvr_drp_arb #(
    .QUEUE_REQUESTS (0)
  ) i_dut (
    .up_rstn (up_rstn),
    .up_clk (up_clk),
    .up_es_enb (up_es_enb),
    .up_es_addr (up_es_addr),
    .up_es_wr (up_es_wr),
    .up_es_wdata (up_es_wdata),
    .up_es_rdata (dut_es_rdata),
    .up_es_ready (dut_es_ready),
    .up_rx_enb (up_rx_enb),
    .up_rx_addr (up_rx_addr),
    .up_rx_wr (up_rx_wr),
    .up_rx_wdata (up_rx_wdata),
    .up_rx_rdata (dut_rx_rdata),
    .up_rx_ready (dut_rx_ready),
    .up_tx_enb (up_tx_enb),
    .up_tx_addr (up_tx_addr),
    .up_tx_wr (up_tx_wr),
    .up_tx_wdata (up_tx_wdata),
    .up_tx_rdata (dut_tx_rdata),
    .up_tx_ready (dut_tx_ready),
    .up_drp_enb (dut_enb),
    .up_drp_addr (dut_addr),
    .up_drp_wr (dut_wr),
    .up_drp_wdata (dut_wdata),
    .up_drp_rdata (up_rdata_s),
    .up_drp_ready (up_ready_s));

  // verbatim copy of the original util_adxcvr_xch arbitration (reference)

  reg     [15:0]  up_es_rdata_int = 'd0;
  reg             up_es_ready_int = 'd0;
  reg     [15:0]  up_rx_rdata_int = 'd0;
  reg             up_rx_ready_int = 'd0;
  reg     [15:0]  up_tx_rdata_int = 'd0;
  reg             up_tx_ready_int = 'd0;
  reg     [ 2:0]  up_sel_int = 'd0;
  reg             up_enb_int = 'd0;
  reg     [11:0]  up_addr_int = 'd0;
  reg             up_wr_int = 'd0;
  reg     [15:0]  up_wdata_int = 'd0;

  always @(negedge up_rstn or posedge up_clk) begin
    if (up_rstn == 1'b0) begin
      up_es_rdata_int <= 15'd0;
      up_es_ready_int <= 1'd0;
      up_rx_rdata_int <= 15'd0;
      up_rx_ready_int <= 1'd0;
      up_tx_rdata_int <= 15'd0;
      up_tx_ready_int <= 1'd0;
      up_sel_int <= 3'd0;
      up_enb_int <= 1'd0;
      up_addr_int <= 12'd0;
      up_wr_int <= 1'd0;
      up_wdata_int <= 15'd0;
    end else begin
      if (up_sel_int == 3'b100) begin
        up_es_rdata_int <= up_rdata_s;
        up_es_ready_int <= up_ready_s;
      end else begin
        up_es_rdata_int <= 15'd0;
        up_es_ready_int <= 1'd0;
      end
      if (up_sel_int == 3'b101) begin
        up_rx_rdata_int <= up_rdata_s;
        up_rx_ready_int <= up_ready_s;
      end else begin
        up_rx_rdata_int <= 15'd0;
        up_rx_ready_int <= 1'd0;
      end
      if (up_sel_int == 3'b110) begin
        up_tx_rdata_int <= up_rdata_s;
        up_tx_ready_int <= up_ready_s;
      end else begin
        up_tx_rdata_int <= 15'd0;
        up_tx_ready_int <= 1'd0;
      end
      if (up_sel_int[2] == 1'b1) begin
        if (up_ready_s == 1'b1) begin
          up_sel_int <= 3'b000;
        end
        up_enb_int <= 1'b0;
        up_addr_int <= 12'd0;
        up_wr_int <= 1'd0;
        up_wdata_int <= 15'd0;
      end else if (up_es_enb == 1'b1) begin
        up_sel_int <= 3'b100;
        up_enb_int <= 1'b1;
        up_addr_int <= up_es_addr;
        up_wr_int <= up_es_wr;
        up_wdata_int <= up_es_wdata;
      end else if (up_rx_enb == 1'b1) begin
        up_sel_int <= 3'b101;
        up_enb_int <= 1'b1;
        up_addr_int <= up_rx_addr;
        up_wr_int <= up_rx_wr;
        up_wdata_int <= up_rx_wdata;
      end else if (up_tx_enb == 1'b1) begin
        up_sel_int <= 3'b110;
        up_enb_int <= 1'b1;
        up_addr_int <= up_tx_addr;
        up_wr_int <= up_tx_wr;
        up_wdata_int <= up_tx_wdata;
      end else begin
        up_sel_int <= 3'b000;
        up_enb_int <= 1'b0;
        up_addr_int <= 12'd0;
        up_wr_int <= 1'd0;
        up_wdata_int <= 15'd0;
      end
    end
  end

  // stimulus: random enables, including while an access is in progress

  integer cycles = 0;
  integer mismatches = 0;

  always @(posedge up_clk) begin
    if (up_rstn == 1'b1 && cycles < 20000) begin
      up_es_enb <= (($random & 7) == 0);
      up_rx_enb <= (($random & 7) == 0);
      up_tx_enb <= (($random & 7) == 0);
      up_es_addr <= $random;
      up_rx_addr <= $random;
      up_tx_addr <= $random;
      up_es_wr <= $random;
      up_rx_wr <= $random;
      up_tx_wr <= $random;
      up_es_wdata <= $random;
      up_rx_wdata <= $random;
      up_tx_wdata <= $random;
    end else begin
      up_es_enb <= 1'b0;
      up_rx_enb <= 1'b0;
      up_tx_enb <= 1'b0;
    end
  end

  always @(negedge up_clk) begin
    if (up_rstn == 1'b1 && cycles < 20010) begin
      cycles <= cycles + 1;
      if ({dut_enb, dut_addr, dut_wr, dut_wdata} !==
          {up_enb_int, up_addr_int, up_wr_int, up_wdata_int} ||
          {dut_es_rdata, dut_es_ready, dut_rx_rdata, dut_rx_ready,
           dut_tx_rdata, dut_tx_ready} !==
          {up_es_rdata_int, up_es_ready_int, up_rx_rdata_int,
           up_rx_ready_int, up_tx_rdata_int, up_tx_ready_int}) begin
        mismatches <= mismatches + 1;
        failed <= 1'b1;
        if (mismatches < 10)
          $display("MISMATCH at cycle %0d", cycles);
      end
    end
  end

  // ---------------------------------------------------------------------
  // part 2: queued mode, independent requesters
  // ---------------------------------------------------------------------

  wire        q_enb;
  wire [11:0] q_addr;
  wire        q_wr;
  wire [15:0] q_wdata;
  reg  [15:0] q_rdata = 16'd0;
  reg         q_ready = 1'b0;
  reg  [ 3:0] q_wait = 4'd0;
  reg         q_busy = 1'b0;
  reg  [11:0] q_drp_addr = 12'd0;
  reg  [15:0] q_mem [0:4095];
  integer     q_overlap = 0;

  always @(posedge up_clk) begin
    q_ready <= 1'b0;
    q_rdata <= $random;
    if (q_busy == 1'b1) begin
      if (q_enb == 1'b1) begin
        q_overlap <= q_overlap + 1;
        failed <= 1'b1;
        $display("ERROR: DRP enable while an access is outstanding");
      end
      if (q_wait == 4'd0) begin
        q_ready <= 1'b1;
        q_rdata <= q_mem[q_drp_addr];
        q_busy <= 1'b0;
      end else begin
        q_wait <= q_wait - 1'b1;
      end
    end else if (q_enb == 1'b1) begin
      q_busy <= 1'b1;
      q_drp_addr <= q_addr;
      q_wait <= $random & 4'hf;
      if (q_wr == 1'b1)
        q_mem[q_addr] <= q_wdata;
    end
  end

  integer k;
  initial begin
    for (k = 0; k < 4096; k = k + 1)
      q_mem[k] = k[15:0] ^ 16'hc3a5;
  end

  wire [2:0]  q_src_enb;
  wire [35:0] q_src_addr;
  wire [2:0]  q_src_wr;
  wire [47:0] q_src_wdata;
  wire [47:0] q_src_rdata;
  wire [2:0]  q_src_ready;
  wire [2:0]  q_src_done;
  integer     q_total_done = 0;

  genvar g;
  generate
  for (g = 0; g < 3; g = g + 1) begin : requester
    reg         enb = 1'b0;
    reg  [11:0] addr = 12'd0;
    reg         wr = 1'b0;
    reg  [15:0] wdata = 16'd0;
    reg         pending = 1'b0;
    integer     issued = 0;
    integer     done = 0;

    // each requester owns a quarter of the address space, so the expected
    // read data depends only on its own writes
    always @(posedge up_clk) begin
      enb <= 1'b0;
      if (up_rstn == 1'b1) begin
        if (pending == 1'b0 && issued < 3000 && ($random & 3) == 0) begin
          enb <= 1'b1;
          addr <= ($random & 12'h3ff) | (g << 10);
          wr <= $random;
          wdata <= $random;
          pending <= 1'b1;
          issued <= issued + 1;
        end
        if (q_src_ready[g] == 1'b1) begin
          if (pending == 1'b0) begin
            failed <= 1'b1;
            $display("ERROR: requester %0d got an unexpected ready", g);
          end
          if (wr == 1'b0 && q_src_rdata[g*16 +: 16] !== q_shadow[addr]) begin
            failed <= 1'b1;
            $display("ERROR: requester %0d read %h from %h, expected %h", g,
              q_src_rdata[g*16 +: 16], addr, q_shadow[addr]);
          end
          if (wr == 1'b1)
            q_shadow[addr] <= wdata;
          pending <= 1'b0;
          done <= done + 1;
        end
      end
    end

    assign q_src_enb[g] = enb;
    assign q_src_addr[g*12 +: 12] = addr;
    assign q_src_wr[g] = wr;
    assign q_src_wdata[g*16 +: 16] = wdata;
  end
  endgenerate

  reg [15:0] q_shadow [0:4095];
  initial begin
    for (k = 0; k < 4096; k = k + 1)
      q_shadow[k] = k[15:0] ^ 16'hc3a5;
  end

  util_adxcvr_drp_arb #(
    .QUEUE_REQUESTS (1)
  ) i_dut_queued (
    .up_rstn (up_rstn),
    .up_clk (up_clk),
    .up_es_enb (q_src_enb[0]),
    .up_es_addr (q_src_addr[11:0]),
    .up_es_wr (q_src_wr[0]),
    .up_es_wdata (q_src_wdata[15:0]),
    .up_es_rdata (q_src_rdata[15:0]),
    .up_es_ready (q_src_ready[0]),
    .up_rx_enb (q_src_enb[1]),
    .up_rx_addr (q_src_addr[23:12]),
    .up_rx_wr (q_src_wr[1]),
    .up_rx_wdata (q_src_wdata[31:16]),
    .up_rx_rdata (q_src_rdata[31:16]),
    .up_rx_ready (q_src_ready[1]),
    .up_tx_enb (q_src_enb[2]),
    .up_tx_addr (q_src_addr[35:24]),
    .up_tx_wr (q_src_wr[2]),
    .up_tx_wdata (q_src_wdata[47:32]),
    .up_tx_rdata (q_src_rdata[47:32]),
    .up_tx_ready (q_src_ready[2]),
    .up_drp_enb (q_enb),
    .up_drp_addr (q_addr),
    .up_drp_wr (q_wr),
    .up_drp_wdata (q_wdata),
    .up_drp_rdata (q_rdata),
    .up_drp_ready (q_ready));

  // summary

  initial begin
    #(`TIMEOUT - 100);
    $display("lockstep: %0d cycles compared, %0d mismatches", cycles, mismatches);
    $display("queued: es %0d/%0d, rx %0d/%0d, tx %0d/%0d requests completed",
      requester[0].done, requester[0].issued, requester[1].done,
      requester[1].issued, requester[2].done, requester[2].issued);
    if (cycles < 20000) failed = 1'b1;
    if (requester[0].done != 3000 || requester[1].done != 3000 ||
        requester[2].done != 3000) begin
      $display("ERROR: queued mode lost requests");
      failed = 1'b1;
    end
  end

endmodule
