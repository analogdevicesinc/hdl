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

// aurora_prbs_gen_check, generator looped back to the checker through a
// channel with random latency, random tready/tvalid gaps and controllable
// corruption, with two lanes. Checks:
//   - lane 0 carries PRBS-31 (x^31 + x^28 + 1), checked against a serial
//     model of the polynomial, first bit in bit 63;
//   - the checker locks and counts no errors on clean data;
//   - inject_err gives exactly one word error;
//   - a single bit flipped on the line gives exactly one word error;
//   - a corrupted burst loses lock, and the checker locks again;
//   - word_valid counts every received word.

module aurora_prbs_gen_check_tb;
  parameter VCD_FILE = "aurora_prbs_gen_check_tb.vcd";

  `define TIMEOUT 2000000
  `include "../../common/tb/tb_base.v"

  localparam LANES = 2;

  reg                     enable = 1'b0;
  reg                     inject_err = 1'b0;
  wire [LANES*64-1:0]     tx_tdata;
  wire                    tx_tvalid;
  reg                     tx_tready = 1'b0;
  reg  [LANES*64-1:0]     rx_tdata = 'd0;
  reg                     rx_tvalid = 1'b0;
  wire                    err_pulse;
  wire                    word_valid;
  wire                    locked;

  aurora_prbs_gen_check #(
    .NUM_OF_LANES (LANES)
  ) i_dut (
    .clk (clk),
    .rst (reset),
    .enable (enable),
    .inject_err (inject_err),
    .m_axis_tdata (tx_tdata),
    .m_axis_tvalid (tx_tvalid),
    .m_axis_tready (tx_tready),
    .s_axis_tdata (rx_tdata),
    .s_axis_tvalid (rx_tvalid),
    .err_pulse (err_pulse),
    .word_valid (word_valid),
    .locked (locked));

  // channel: random tready, a FIFO, random output gaps

  reg  [LANES*64-1:0]     fifo [0:63];
  integer                 wr_ptr = 0;
  integer                 rd_ptr = 0;
  reg                     flip_one = 1'b0;
  reg                     corrupt = 1'b0;

  always @(posedge clk) begin
    tx_tready <= ($random & 3) != 0;
    if (tx_tvalid && tx_tready) begin
      fifo[wr_ptr % 64] <= tx_tdata;
      wr_ptr <= wr_ptr + 1;
    end
    rx_tvalid <= 1'b0;
    if ((rd_ptr < wr_ptr) && (($random & 7) != 0)) begin
      rx_tvalid <= 1'b1;
      rx_tdata <= fifo[rd_ptr % 64];
      if (flip_one) begin
        rx_tdata <= fifo[rd_ptr % 64] ^ ({{(LANES*64-1){1'b0}}, 1'b1} <<
          ($unsigned($random) % (LANES*64)));
        flip_one <= 1'b0;
      end
      if (corrupt)
        rx_tdata <= {$random, $random, $random, $random};
      rd_ptr <= rd_ptr + 1;
    end
  end

  // serial PRBS-31 model of lane 0, checked against every word sent

  reg  [30:0]  serial_state = 31'd0;
  reg          serial_seeded = 1'b0;
  reg  [63:0]  serial_word;
  integer      b;
  integer      words_checked = 0;

  always @(posedge clk) begin
    if (tx_tvalid && tx_tready && !inject_err && !i_dut.inject_pending) begin
      if (!serial_seeded) begin
        serial_state = tx_tdata[30:0];
        serial_seeded = 1'b1;
      end else begin
        for (b = 63; b >= 0; b = b - 1) begin
          serial_word[b] = serial_state[30] ^ serial_state[27];
          serial_state = {serial_state[29:0], serial_word[b]};
        end
        words_checked = words_checked + 1;
        if (serial_word !== tx_tdata[63:0]) begin
          $display("ERROR: lane 0 word %h, PRBS-31 gives %h", tx_tdata[63:0],
            serial_word);
          failed = 1'b1;
        end
      end
    end else if (tx_tvalid && tx_tready) begin
      // the injected word: advance the model, do not compare
      for (b = 63; b >= 0; b = b - 1) begin
        serial_word[b] = serial_state[30] ^ serial_state[27];
        serial_state = {serial_state[29:0], serial_word[b]};
      end
    end
  end

  // the lanes must carry different sequences
  always @(posedge clk) begin
    if (tx_tvalid && (tx_tdata[63:0] == tx_tdata[127:64])) begin
      $display("ERROR: lanes carry the same data");
      failed = 1'b1;
    end
  end

  integer errors = 0;
  integer words = 0;
  integer rx_words = 0;
  integer lock_losses = 0;
  reg     locked_d = 1'b0;

  always @(posedge clk) begin
    if (err_pulse) errors = errors + 1;
    if (word_valid) words = words + 1;
    if (rx_tvalid) rx_words = rx_words + 1;
    locked_d <= locked;
    if (locked_d && !locked) lock_losses = lock_losses + 1;
  end

  task run;
    input integer cycles;
    begin
      repeat (cycles) @(posedge clk);
    end
  endtask

  task expect_errors;
    input [255:0] what;
    input integer n;
    begin
      if (errors != n) begin
        $display("ERROR: %0s: %0d word errors, expected %0d", what, errors, n);
        failed = 1'b1;
      end
      errors = 0;
    end
  endtask

  initial begin
    @(negedge reset);
    run(20);
    if (tx_tvalid || locked || err_pulse) begin
      $display("ERROR: activity while disabled");
      failed = 1'b1;
    end

    enable = 1'b1;
    run(200);
    if (!locked) begin
      $display("ERROR: checker did not lock");
      failed = 1'b1;
    end
    run(2000);
    expect_errors("clean data", 0);

    // inject_err: one word error

    @(posedge clk) inject_err <= 1'b1;
    @(posedge clk) inject_err <= 1'b0;
    run(500);
    expect_errors("inject_err", 1);

    // single bit flips on the line, either lane

    repeat (10) begin
      @(posedge clk) flip_one <= 1'b1;
      run(100);
    end
    expect_errors("single bit flips", 10);
    if (lock_losses != 0) begin
      $display("ERROR: lock lost on single errors");
      failed = 1'b1;
    end

    // corrupted burst: lock lost, then locked again

    corrupt = 1'b1;
    run(300);
    corrupt = 1'b0;
    run(500);
    if (lock_losses != 1 || !locked) begin
      $display("ERROR: burst: %0d lock losses, locked %b", lock_losses, locked);
      failed = 1'b1;
    end
    errors = 0;
    run(2000);
    expect_errors("after relock", 0);

    // disable: no more words

    enable = 1'b0;
    run(200);
    if (words != rx_words) begin
      $display("ERROR: word_valid %0d, received %0d", words, rx_words);
      failed = 1'b1;
    end
    if (words_checked < 1000) begin
      $display("ERROR: only %0d words checked against the serial model",
        words_checked);
      failed = 1'b1;
    end
    $display("words %0d, serial model checks %0d", words, words_checked);
  end

endmodule
