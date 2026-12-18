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

// axi_aurora_status: registers, user_clk event counters through the Gray
// code crossing, the 64-bit payload word counter snapshot, clear and
// inject actions, the reset outputs, the user_clk watchdog, the GT PRBS
// controls, the core reset hold during a GT PRBS test and the GT reset
// recovery, also after a GT PRBS test (GT_PRBS_CTRL = GT_RECOVERY = 1,
// default; axi_aurora_status_nogt_tb runs both 0).

module axi_aurora_status_tb;
  parameter VCD_FILE = "axi_aurora_status_tb.vcd";
  parameter GT_PRBS_CTRL = 1;
  parameter GT_RECOVERY = 1;

  `define TIMEOUT 2000000
  `include "../../common/tb/tb_base.v"

  wire up_rstn = ~reset;
  wire up_clk = clk;

  // user_clk faster than up_clk, can be stopped; init_clk slower

  reg user_clk = 1'b0;
  reg user_clk_run = 1'b1;
  reg init_clk = 1'b0;
  always #3.1 user_clk = user_clk_run ? ~user_clk : user_clk;
  always #13.7 init_clk = ~init_clk;

  reg gt_prbs_clk = 1'b0;
  always #2.9 gt_prbs_clk = ~gt_prbs_clk;
  wire [3:0] gt_prbs_sel;
  wire gt_prbs_cnt_reset;
  wire gt_prbs_force_err;

  reg         channel_up = 1'b0;
  reg  [1:0]  lane_up = 2'b00;
  reg         soft_err = 1'b0;
  reg         hard_err = 1'b0;
  reg         gt_pll_lock = 1'b1;
  reg         mmcm_not_locked = 1'b1;
  reg  [1:0]  rx_reset_done = 2'b00;
  reg  [1:0]  tx_reset_done = 2'b00;
  reg         payload_err = 1'b0;
  reg         payload_valid = 1'b0;
  reg         payload_locked = 1'b0;
  wire        payload_enable;
  wire        payload_inject_err;
  wire        pma_init;
  wire        reset_pb;

  reg         s_axi_awvalid = 1'b0;
  reg  [11:0] s_axi_awaddr = 12'd0;
  wire        s_axi_awready;
  reg         s_axi_wvalid = 1'b0;
  reg  [31:0] s_axi_wdata = 32'd0;
  wire        s_axi_wready;
  wire        s_axi_bvalid;
  wire [ 1:0] s_axi_bresp;
  reg         s_axi_arvalid = 1'b0;
  reg  [11:0] s_axi_araddr = 12'd0;
  wire        s_axi_arready;
  wire        s_axi_rvalid;
  wire [ 1:0] s_axi_rresp;
  wire [31:0] s_axi_rdata;

  axi_aurora_status #(
    .ID (5),
    .NUM_OF_LANES (2),
    .PAYLOAD_CHECKER (1),
    .GT_PRBS_CTRL (GT_PRBS_CTRL),
    .GT_RECOVERY (GT_RECOVERY),
    .GT_RECOVERY_WAIT_BITS (8),
    .GT_RECOVERY_PULSE_BITS (4)
  ) i_dut (
    .user_clk (user_clk),
    .channel_up (channel_up),
    .lane_up (lane_up),
    .soft_err (soft_err),
    .hard_err (hard_err),
    .gt_pll_lock (gt_pll_lock),
    .mmcm_not_locked (mmcm_not_locked),
    .rx_reset_done (rx_reset_done),
    .tx_reset_done (tx_reset_done),
    .payload_err (payload_err),
    .payload_valid (payload_valid),
    .payload_locked (payload_locked),
    .payload_enable (payload_enable),
    .payload_inject_err (payload_inject_err),
    .gt_prbs_clk (gt_prbs_clk),
    .gt_prbs_sel (gt_prbs_sel),
    .gt_prbs_cnt_reset (gt_prbs_cnt_reset),
    .gt_prbs_force_err (gt_prbs_force_err),
    .init_clk (init_clk),
    .pma_init (pma_init),
    .reset_pb (reset_pb),
    .s_axi_aclk (up_clk),
    .s_axi_aresetn (up_rstn),
    .s_axi_awvalid (s_axi_awvalid),
    .s_axi_awaddr (s_axi_awaddr),
    .s_axi_awprot (3'd0),
    .s_axi_awready (s_axi_awready),
    .s_axi_wvalid (s_axi_wvalid),
    .s_axi_wdata (s_axi_wdata),
    .s_axi_wstrb (4'hf),
    .s_axi_wready (s_axi_wready),
    .s_axi_bvalid (s_axi_bvalid),
    .s_axi_bresp (s_axi_bresp),
    .s_axi_bready (1'b1),
    .s_axi_arvalid (s_axi_arvalid),
    .s_axi_araddr (s_axi_araddr),
    .s_axi_arprot (3'd0),
    .s_axi_arready (s_axi_arready),
    .s_axi_rvalid (s_axi_rvalid),
    .s_axi_rresp (s_axi_rresp),
    .s_axi_rdata (s_axi_rdata),
    .s_axi_rready (1'b1));

  task axi_write;
    input [11:0] addr;
    input [31:0] data;
    begin
      @(posedge up_clk);
      s_axi_awvalid <= 1'b1;
      s_axi_awaddr <= addr;
      s_axi_wvalid <= 1'b1;
      s_axi_wdata <= data;
      @(posedge up_clk);
      while (s_axi_awvalid || s_axi_wvalid) begin
        if (s_axi_awready) s_axi_awvalid <= 1'b0;
        if (s_axi_wready) s_axi_wvalid <= 1'b0;
        @(posedge up_clk);
      end
      while (!s_axi_bvalid) @(posedge up_clk);
    end
  endtask

  task axi_read;
    input  [11:0] addr;
    output [31:0] data;
    begin
      @(posedge up_clk);
      s_axi_arvalid <= 1'b1;
      s_axi_araddr <= addr;
      @(posedge up_clk);
      while (!s_axi_arready) @(posedge up_clk);
      s_axi_arvalid <= 1'b0;
      while (!s_axi_rvalid) @(posedge up_clk);
      data = s_axi_rdata;
      @(posedge up_clk);
    end
  endtask

  task check;
    input [255:0] what;
    input [31:0] got;
    input [31:0] exp;
    begin
      if (got !== exp) begin
        $display("ERROR: %0s: got %h, expected %h", what, got, exp);
        failed = 1'b1;
      end
    end
  endtask

  task settle;
    begin
      repeat (10) @(posedge up_clk);
    end
  endtask

  // events in user_clk

  task user_pulses;
    input integer which;
    input integer count;
    input integer width;
    integer i;
    begin
      for (i = 0; i < count; i = i + 1) begin
        @(posedge user_clk);
        case (which)
          0: soft_err <= 1'b1;
          1: hard_err <= 1'b1;
          2: payload_err <= 1'b1;
        endcase
        repeat (width - 1) @(posedge user_clk);
        @(posedge user_clk);
        soft_err <= 1'b0;
        hard_err <= 1'b0;
        payload_err <= 1'b0;
        repeat ($unsigned($random) % 5) @(posedge user_clk);
      end
    end
  endtask

  // inject pulses seen in user_clk

  integer inject_count = 0;
  always @(posedge user_clk) begin
    if (payload_inject_err == 1'b1)
      inject_count <= inject_count + 1;
  end

  reg pma_init_seen = 1'b0;
  reg reset_pb_seen = 1'b0;
  always @(posedge pma_init) pma_init_seen = 1'b1;
  always @(posedge reset_pb) reset_pb_seen = 1'b1;

  // pma_init pulses and their reset_pb cover
  integer pma_init_count = 0;
  reg pma_init_without_reset_pb = 1'b0;
  always @(posedge pma_init) pma_init_count = pma_init_count + 1;
  always @(posedge init_clk) begin
    if ((pma_init == 1'b1) && (reset_pb == 1'b0) && (user_clk_run == 1'b1))
      pma_init_without_reset_pb <= 1'b1;
  end

  // pulses (rising edges) and the high cycles of each output
  integer gt_cnt_reset_count = 0;
  integer gt_cnt_reset_cycles = 0;
  integer gt_force_err_count = 0;
  integer gt_force_err_cycles = 0;
  reg gt_prbs_cnt_reset_d = 1'b0;
  reg gt_prbs_force_err_d = 1'b0;
  always @(posedge gt_prbs_clk) begin
    gt_prbs_cnt_reset_d <= gt_prbs_cnt_reset;
    gt_prbs_force_err_d <= gt_prbs_force_err;
    if (gt_prbs_cnt_reset == 1'b1)
      gt_cnt_reset_cycles <= gt_cnt_reset_cycles + 1;
    if ((gt_prbs_cnt_reset == 1'b1) && (gt_prbs_cnt_reset_d == 1'b0))
      gt_cnt_reset_count <= gt_cnt_reset_count + 1;
    if (gt_prbs_force_err == 1'b1)
      gt_force_err_cycles <= gt_force_err_cycles + 1;
    if ((gt_prbs_force_err == 1'b1) && (gt_prbs_force_err_d == 1'b0))
      gt_force_err_count <= gt_force_err_count + 1;
  end

  // payload word counter snapshot: background reads of LO then HI

  reg [31:0] r;
  reg [31:0] lo;
  reg [31:0] hi;
  reg [63:0] words;
  reg [63:0] words_prev;
  integer i;

  initial begin
    // start the payload word counter just below a 32-bit carry
    i_dut.user_payload_words = 64'h0000_0002_ffff_f000;

    @(negedge reset);
    settle;

    // reset values

    axi_read(12'h000, r); check("VERSION", r, 32'h00010061);
    axi_read(12'h004, r); check("ID", r, 32'd5);
    axi_read(12'h00c, r); check("MAGIC", r, 32'h41555241);
    axi_read(12'h010, r); check("SYNTH", r,
      ((GT_RECOVERY != 0) ? 32'h00000400 : 32'h0) |
      ((GT_PRBS_CTRL != 0) ? 32'h00000302 : 32'h00000102));
    axi_write(12'h008, 32'h12345678);
    axi_read(12'h008, r); check("SCRATCH", r, 32'h12345678);
    axi_read(12'h080, r); check("CONTROL reset", r, 32'h00000010);
    check("payload_enable reset", payload_enable, 1'b1);
    repeat (10) @(posedge init_clk);
    check("pma_init released", pma_init, 1'b0);
    check("reset_pb released", reset_pb, 1'b0);

    // status levels

    gt_pll_lock = 1'b1;
    mmcm_not_locked = 1'b0;
    rx_reset_done = 2'b11;
    tx_reset_done = 2'b01;
    lane_up = 2'b11;
    channel_up = 1'b1;
    payload_locked = 1'b1;
    settle;
    axi_read(12'h040, r); check("STATUS", r, 32'h000000d7);
    tx_reset_done = 2'b11;
    hard_err = 1'b1;
    settle;
    axi_read(12'h040, r); check("STATUS hard_err", r, 32'h000000ff);
    hard_err = 1'b0;
    axi_read(12'h044, r); check("LANE_UP", r, 32'h00000003);
    lane_up = 2'b01;
    settle;
    axi_read(12'h044, r); check("LANE_UP 1", r, 32'h00000001);
    // the hard_err level above counted one assertion
    axi_read(12'h04c, r); check("HARD_ERR level", r, 32'd1);

    // counters

    user_pulses(0, 20, 3);
    user_pulses(1, 7, 2);
    user_pulses(2, 13, 1);
    settle;
    axi_read(12'h048, r); check("SOFT_ERR cycles", r, 32'd60);
    axi_read(12'h04c, r); check("HARD_ERR", r, 32'd8);
    axi_read(12'h054, r); check("PAYLOAD_ERRORS", r, 32'd13);

    // link drops

    for (i = 0; i < 3; i = i + 1) begin
      channel_up = 1'b0;
      settle;
      channel_up = 1'b1;
      settle;
    end
    axi_read(12'h050, r); check("LINK_DROPS", r, 32'd3);

    // payload words: count continuously across the 32-bit carry and read
    // LO then HI; each pair must be one consistent, increasing value

    axi_read(12'h058, lo);
    axi_read(12'h05c, hi);
    check("PAYLOAD_WORDS start HI", hi, 32'd2);
    check("PAYLOAD_WORDS start LO", lo, 32'hffff_f000);
    words_prev = {hi, lo};
    payload_valid = 1'b1;
    for (i = 0; i < 200; i = i + 1) begin
      axi_read(12'h058, lo);
      repeat ($unsigned($random) % 7) @(posedge up_clk);
      axi_read(12'h05c, hi);
      words = {hi, lo};
      if ((words < words_prev) || (words - words_prev > 64'd200)) begin
        $display("ERROR: PAYLOAD_WORDS %h after %h", words, words_prev);
        failed = 1'b1;
      end
      words_prev = words;
    end
    payload_valid = 1'b0;
    if (words_prev[63:32] != 32'd3) begin
      $display("ERROR: PAYLOAD_WORDS did not carry: %h", words_prev);
      failed = 1'b1;
    end
    settle;
    axi_read(12'h058, lo);
    axi_read(12'h05c, hi);
    check("PAYLOAD_WORDS final", {hi, lo} - 64'h0000_0002_ffff_f000,
      i_dut.user_payload_words - 64'h0000_0002_ffff_f000);

    // clear counters

    axi_write(12'h084, 32'h1);
    axi_read(12'h048, r); check("SOFT_ERR clear", r, 32'd0);
    axi_read(12'h04c, r); check("HARD_ERR clear", r, 32'd0);
    axi_read(12'h050, r); check("LINK_DROPS clear", r, 32'd0);
    axi_read(12'h054, r); check("PAYLOAD_ERRORS clear", r, 32'd0);
    axi_read(12'h058, lo);
    axi_read(12'h05c, hi);
    check("PAYLOAD_WORDS clear LO", lo, 32'd0);
    check("PAYLOAD_WORDS clear HI", hi, 32'd0);
    user_pulses(0, 5, 1);
    user_pulses(2, 4, 1);
    settle;
    axi_read(12'h048, r); check("SOFT_ERR after clear", r, 32'd5);
    axi_read(12'h054, r); check("PAYLOAD_ERRORS after clear", r, 32'd4);
    axi_read(12'h084, r); check("ACTION reads 0", r, 32'd0);

    // inject

    axi_write(12'h084, 32'h2);
    settle;
    axi_write(12'h084, 32'h2);
    settle;
    check("inject pulses", inject_count, 32'd2);

    // GT PRBS controls; reset_pb is held while a pattern is selected

    pma_init_count = 0;
    axi_write(12'h080, 32'h00005010);
    settle;
    check("reset_pb in gt prbs", reset_pb, (GT_PRBS_CTRL != 0) ? 1'b1 : 1'b0);
    axi_read(12'h080, r);
    check("CONTROL gt_prbs_sel", r, (GT_PRBS_CTRL != 0) ? 32'h00005010 : 32'h00000010);
    check("gt_prbs_sel", gt_prbs_sel, (GT_PRBS_CTRL != 0) ? 4'd5 : 4'd0);
    axi_write(12'h084, 32'h4);
    settle;
    axi_write(12'h084, 32'h8);
    settle;
    axi_write(12'h084, 32'h8);
    settle;
    check("gt_prbs_cnt_reset pulses", gt_cnt_reset_count, (GT_PRBS_CTRL != 0) ? 1 : 0);
    check("gt_prbs_force_err pulses", gt_force_err_count, (GT_PRBS_CTRL != 0) ? 2 : 0);
    check("gt_prbs_cnt_reset cycles", gt_cnt_reset_cycles, (GT_PRBS_CTRL != 0) ? 8 : 0);
    check("gt_prbs_force_err cycles", gt_force_err_cycles, (GT_PRBS_CTRL != 0) ? 2 : 0);
    check("no payload inject from gt actions", inject_count, 32'd2);

    // leaving the GT PRBS test pulses pma_init (a recovery) with reset_pb

    pma_init_without_reset_pb = 1'b0;
    axi_write(12'h080, 32'h0);
    settle;
    check("gt_prbs_sel off", gt_prbs_sel, 4'd0);
    repeat (40) @(posedge up_clk);
    check("payload_enable off", payload_enable, 1'b0);
    check("gt prbs exit pma_init", pma_init_count,
      ((GT_PRBS_CTRL != 0) && (GT_RECOVERY != 0)) ? 1 : 0);
    axi_read(12'h060, r); check("gt prbs exit RECOVERIES", r,
      ((GT_PRBS_CTRL != 0) && (GT_RECOVERY != 0)) ? 1 : 0);
    check("gt prbs exit pma_init with reset_pb", pma_init_without_reset_pb, 1'b0);
    check("reset_pb after gt prbs", reset_pb, 1'b0);
    check("pma_init after gt prbs", pma_init, 1'b0);

    // not when disabled, nor while software holds pma_init

    axi_write(12'h080, 32'h00007100);
    settle;
    axi_write(12'h080, 32'h00000100);
    repeat (40) @(posedge up_clk);
    axi_write(12'h080, 32'h00007000);
    settle;
    axi_write(12'h080, 32'h00000001);
    repeat (40) @(posedge up_clk);
    axi_write(12'h080, 32'h0);
    repeat (40) @(posedge up_clk);
    // the second one is the software pma_init
    check("no gt prbs exit pma_init", pma_init_count,
      ((GT_PRBS_CTRL != 0) && (GT_RECOVERY != 0)) ? 2 : 1);
    axi_read(12'h060, r); check("no gt prbs exit RECOVERIES", r,
      ((GT_PRBS_CTRL != 0) && (GT_RECOVERY != 0)) ? 1 : 0);
    axi_write(12'h084, 32'h1);
    axi_read(12'h060, r); check("RECOVERIES clear after gt prbs", r, 32'd0);
    axi_write(12'h080, 32'h12);
    repeat (5) @(posedge user_clk);
    check("reset_pb", reset_pb, 1'b1);
    check("pma_init with reset_pb", pma_init, 1'b0);
    axi_read(12'h080, r); check("CONTROL", r, 32'h00000012);
    axi_write(12'h080, 32'h11);
    repeat (5) @(posedge init_clk);
    check("pma_init", pma_init, 1'b1);
    check("reset_pb during pma_init", reset_pb, 1'b1);
    axi_write(12'h080, 32'h10);
    repeat (5) @(posedge init_clk);
    repeat (5) @(posedge user_clk);
    check("pma_init release", pma_init, 1'b0);
    check("reset_pb release", reset_pb, 1'b0);

    // a stopped user_clk: not alive, channel down, one link drop, reset_pb
    // still asserts without the clock

    user_clk_run = 1'b0;
    repeat (5000) @(posedge up_clk);
    axi_read(12'h040, r); check("STATUS user_clk dead", r & 32'h000000c1, 32'h0);
    axi_read(12'h044, r); check("LANE_UP user_clk dead", r, 32'h0);
    axi_read(12'h050, r); check("LINK_DROPS user_clk dead", r, 32'd1);
    axi_write(12'h080, 32'h12);
    settle;
    check("reset_pb without user_clk", reset_pb, 1'b1);
    axi_write(12'h080, 32'h10);
    user_clk_run = 1'b1;
    repeat (5000) @(posedge up_clk);
    axi_read(12'h040, r); check("STATUS user_clk back", r & 32'h000000c1, 32'h000000c1);
    check("reset_pb after user_clk back", reset_pb, 1'b0);

    // pma_init and reset_pb while the interface is in reset

    pma_init_seen = 1'b0;
    reset_pb_seen = 1'b0;
    do_trigger_reset;
    repeat (10) @(posedge init_clk);
    check("pma_init in reset", pma_init_seen, 1'b1);
    check("reset_pb in reset", reset_pb_seen, 1'b1);
    check("pma_init after reset", pma_init, 1'b0);
    check("reset_pb after reset", reset_pb, 1'b0);

    // GT reset recovery: gt_pll_lock low for 2^8 up_clk cycles pulses
    // pma_init (with reset_pb) for 2^4 cycles, retried while it stays low

    pma_init_count = 0;
    pma_init_without_reset_pb = 1'b0;
    axi_read(12'h060, r); check("RECOVERIES reset", r, 32'd0);
    gt_pll_lock = 1'b0;
    repeat (256 + 100) @(posedge up_clk);
    check("recovery pma_init pulses", pma_init_count, (GT_RECOVERY != 0) ? 1 : 0);
    axi_read(12'h060, r); check("RECOVERIES", r, (GT_RECOVERY != 0) ? 1 : 0);
    repeat (256 + 16) @(posedge up_clk);
    check("recovery retry pulses", pma_init_count, (GT_RECOVERY != 0) ? 2 : 0);
    axi_read(12'h060, r); check("RECOVERIES retry", r, (GT_RECOVERY != 0) ? 2 : 0);
    gt_pll_lock = 1'b1;
    repeat (1000) @(posedge up_clk);
    check("no recovery while locked", pma_init_count, (GT_RECOVERY != 0) ? 2 : 0);
    check("pma_init with reset_pb", pma_init_without_reset_pb, 1'b0);
    check("pma_init after recovery", pma_init, 1'b0);
    check("reset_pb after recovery", reset_pb, 1'b0);

    // not while software holds pma_init

    axi_write(12'h080, 32'h11);
    gt_pll_lock = 1'b0;
    repeat (1000) @(posedge up_clk);
    axi_read(12'h060, r); check("no recovery in pma_init", r, (GT_RECOVERY != 0) ? 2 : 0);
    axi_write(12'h080, 32'h10);
    gt_pll_lock = 1'b1;
    settle;

    // not when disabled

    pma_init_count = 0;
    axi_write(12'h080, 32'h110);
    axi_read(12'h080, r);
    check("CONTROL recovery disable", r, (GT_RECOVERY != 0) ? 32'h110 : 32'h10);
    gt_pll_lock = 1'b0;
    repeat (1000) @(posedge up_clk);
    check("no recovery when disabled", pma_init_count, 0);
    gt_pll_lock = 1'b1;
    axi_write(12'h080, 32'h10);

    // the clear action clears the recovery count

    axi_write(12'h084, 32'h1);
    settle;
    axi_read(12'h060, r); check("RECOVERIES clear", r, 32'd0);

    $display("status checks done");
  end

endmodule
