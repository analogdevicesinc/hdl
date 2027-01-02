// ***************************************************************************
// ***************************************************************************
// Copyright (C) 2027 Analog Devices, Inc. All rights reserved.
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

// Software sync mode of the data offload, with its BRAM storage. Software waits
// until the FSM waits for a trigger and then writes SYNC_TRIGGER once. Each
// write must start one transfer, in RX and in TX, with a fast and with a slow
// data clock, also right after the change from hardware to software mode.
// Without a write, and with a write in hardware mode, no transfer may start.

module data_offload_sw_sync_tb;
  parameter VCD_FILE = "data_offload_sw_sync_tb.vcd";

  `define TIMEOUT 200000
  `include "../../common/tb/tb_base.v"

  wire [3:0] chain_fail;
  wire [3:0] chain_done;

  data_offload_sw_sync_tb_chain #(
    .TX_OR_RXN_PATH (0),
    .DATA_CLK_HALF_PERIOD (2)
  ) i_rx_fast (
    .fail (chain_fail[0]),
    .done (chain_done[0]));

  data_offload_sw_sync_tb_chain #(
    .TX_OR_RXN_PATH (0),
    .DATA_CLK_HALF_PERIOD (15)
  ) i_rx_slow (
    .fail (chain_fail[1]),
    .done (chain_done[1]));

  data_offload_sw_sync_tb_chain #(
    .TX_OR_RXN_PATH (1),
    .DATA_CLK_HALF_PERIOD (2)
  ) i_tx_fast (
    .fail (chain_fail[2]),
    .done (chain_done[2]));

  data_offload_sw_sync_tb_chain #(
    .TX_OR_RXN_PATH (1),
    .DATA_CLK_HALF_PERIOD (15)
  ) i_tx_slow (
    .fail (chain_fail[3]),
    .done (chain_done[3]));

  // a chain that is not done at the end of the simulation is a failure too
  always @(posedge clk) begin
    failed <= (|chain_fail) | ~(&chain_done);
  end

endmodule

// Data offload, storage, a data source that always has data, a sink that always
// takes it, and the software side on the AXI4-Lite interface.

module data_offload_sw_sync_tb_chain #(
  parameter TX_OR_RXN_PATH = 0,
  parameter DATA_CLK_HALF_PERIOD = 2,
  parameter NUM_TRIGGERS = 32
) (
  output  reg fail = 1'b0,
  output  reg done = 1'b0
);

  localparam DW = 64;
  localparam LW = 10;
  localparam BEATS = 8;

  localparam ADDR_TRANSFER_LENGTH = 16'h001c;
  localparam ADDR_CONTROL = 16'h0088;
  localparam ADDR_SYNC_TRIGGER = 16'h0100;
  localparam ADDR_SYNC_CONFIG = 16'h0104;
  localparam ADDR_FSM_DBG = 16'h0200;

  localparam HARDWARE = 32'd1;
  localparam SOFTWARE = 32'd2;

  reg             up_clk = 1'b0;
  reg             data_clk = 1'b0;
  reg             resetn = 1'b0;
  reg             init_req = 1'b0;

  reg             awvalid = 1'b0;
  reg   [15:0]    awaddr = 'd0;
  reg   [31:0]    wdata = 'd0;
  wire            awready;
  wire            bvalid;
  reg             arvalid = 1'b0;
  reg   [15:0]    araddr = 'd0;
  wire            arready;
  wire            rvalid;
  wire  [31:0]    rdata;

  reg   [ 2:0]    src_beat = 'd0;
  wire            src_ready;
  wire            dst_valid;
  wire            dst_last;

  wire            wr_axis_ready;
  wire            wr_axis_valid;
  wire  [DW-1:0]  wr_axis_data;
  wire            wr_axis_last;
  wire  [DW/8-1:0] wr_axis_keep;
  wire            rd_axis_ready;
  wire            rd_axis_valid;
  wire  [DW-1:0]  rd_axis_data;
  wire            rd_axis_last;
  wire  [DW/8-1:0] rd_axis_keep;
  wire            wr_request_enable;
  wire            wr_request_valid;
  wire            wr_request_ready;
  wire  [LW-1:0]  wr_request_length;
  wire  [LW-1:0]  wr_response_measured_length;
  wire            wr_response_eot;
  wire            rd_request_enable;
  wire            rd_request_valid;
  wire            rd_request_ready;
  wire  [LW-1:0]  rd_request_length;
  wire            rd_response_eot;

  reg   [31:0]    fsm_dbg = 'd0;
  integer         transfers = 0;
  integer         expected = 0;
  integer         n;

  wire            fsm_wait_sync = TX_OR_RXN_PATH ? (fsm_dbg[11:8] == 4'h4) :
                                                   (fsm_dbg[4:0] == 5'h04);

  always #5 up_clk <= ~up_clk;
  always #DATA_CLK_HALF_PERIOD data_clk <= ~data_clk;

  // the source sends packets of one buffer
  always @(posedge data_clk) begin
    if (src_ready == 1'b1) begin
      src_beat <= src_beat + 1'b1;
    end
  end

  // RX: a buffer was captured, TX: a buffer was played
  always @(posedge data_clk) begin
    if (TX_OR_RXN_PATH ? (dst_valid & dst_last) :
                         (src_ready & (src_beat == BEATS-1))) begin
      transfers <= transfers + 1;
    end
  end

  task up_write;
    input [15:0] addr;
    input [31:0] data;
  begin
    awvalid <= 1'b1;
    awaddr <= addr;
    wdata <= data;
    @(posedge up_clk);
    while (awready == 1'b0) @(posedge up_clk);
    awvalid <= 1'b0;
    while (bvalid == 1'b0) @(posedge up_clk);
    @(posedge up_clk);
  end
  endtask

  task up_read_fsm_dbg;
  begin
    arvalid <= 1'b1;
    araddr <= ADDR_FSM_DBG;
    @(posedge up_clk);
    while (arready == 1'b0) @(posedge up_clk);
    arvalid <= 1'b0;
    while (rvalid == 1'b0) @(posedge up_clk);
    fsm_dbg <= rdata;
    @(posedge up_clk);
  end
  endtask

  initial begin
    repeat (20) @(posedge up_clk);
    resetn <= 1'b1;
    repeat (20) @(posedge up_clk);
    up_write(ADDR_TRANSFER_LENGTH, 32'd0);
    up_write(ADDR_CONTROL, 32'd2);
    up_write(ADDR_SYNC_CONFIG, SOFTWARE);
    repeat (20) @(posedge up_clk);
    init_req <= 1'b1;

    for (n = 0; n < NUM_TRIGGERS; n = n + 1) begin
      up_read_fsm_dbg;
      while (fsm_wait_sync == 1'b0) up_read_fsm_dbg;

      if (n[0] == 1'b1) begin
        up_write(ADDR_SYNC_CONFIG, HARDWARE);
        repeat (40) @(posedge up_clk);
        up_write(ADDR_SYNC_TRIGGER, 32'd1);
      end
      repeat (40 + n) @(posedge up_clk);
      if (transfers != expected) begin
        $display("%m: transfer without a trigger before trigger %0d", n);
        fail <= 1'b1;
      end
      if (n[0] == 1'b1) begin
        up_write(ADDR_SYNC_CONFIG, SOFTWARE);
      end

      expected = transfers + 1;
      up_write(ADDR_SYNC_TRIGGER, 32'd1);
      repeat (100) @(posedge up_clk);
      if (transfers != expected) begin
        $display("%m: trigger %0d started %0d transfers", n,
          transfers - expected + 1);
        fail <= 1'b1;
        expected = transfers;
      end
    end
    done <= 1'b1;
  end

  data_offload #(
    .MEM_SIZE_LOG2 (LW),
    .TX_OR_RXN_PATH (TX_OR_RXN_PATH),
    .SRC_DATA_WIDTH (DW),
    .DST_DATA_WIDTH (DW)
  ) i_data_offload (
    .s_axi_aclk (up_clk),
    .s_axi_aresetn (resetn),
    .s_axi_awvalid (awvalid),
    .s_axi_awaddr (awaddr),
    .s_axi_awprot (3'd0),
    .s_axi_awready (awready),
    .s_axi_wvalid (awvalid),
    .s_axi_wdata (wdata),
    .s_axi_wstrb (4'hf),
    .s_axi_wready (),
    .s_axi_bvalid (bvalid),
    .s_axi_bresp (),
    .s_axi_bready (1'b1),
    .s_axi_arvalid (arvalid),
    .s_axi_araddr (araddr),
    .s_axi_arprot (3'd0),
    .s_axi_arready (arready),
    .s_axi_rvalid (rvalid),
    .s_axi_rready (1'b1),
    .s_axi_rresp (),
    .s_axi_rdata (rdata),
    .s_axis_aclk (data_clk),
    .s_axis_aresetn (resetn),
    .s_axis_ready (src_ready),
    .s_axis_valid (1'b1),
    .s_axis_data ({61'd0, src_beat}),
    .s_axis_last (src_beat == BEATS-1),
    .s_axis_keep (8'hff),
    .m_axis_aclk (data_clk),
    .m_axis_aresetn (resetn),
    .m_axis_ready (1'b1),
    .m_axis_valid (dst_valid),
    .m_axis_data (),
    .m_axis_last (dst_last),
    .m_axis_keep (),
    .init_req (init_req),
    .sync_ext (1'b0),
    .m_storage_axis_ready (wr_axis_ready),
    .m_storage_axis_valid (wr_axis_valid),
    .m_storage_axis_data (wr_axis_data),
    .m_storage_axis_last (wr_axis_last),
    .m_storage_axis_keep (wr_axis_keep),
    .s_storage_axis_ready (rd_axis_ready),
    .s_storage_axis_valid (rd_axis_valid),
    .s_storage_axis_data (rd_axis_data),
    .s_storage_axis_last (rd_axis_last),
    .s_storage_axis_keep (rd_axis_keep),
    .wr_request_enable (wr_request_enable),
    .wr_request_valid (wr_request_valid),
    .wr_request_ready (wr_request_ready),
    .wr_request_length (wr_request_length),
    .wr_response_measured_length (wr_response_measured_length),
    .wr_response_eot (wr_response_eot),
    .wr_overflow (1'b0),
    .rd_request_enable (rd_request_enable),
    .rd_request_valid (rd_request_valid),
    .rd_request_ready (rd_request_ready),
    .rd_request_length (rd_request_length),
    .rd_response_eot (rd_response_eot),
    .rd_underflow (1'b0),
    .ddr_calib_done (1'b1));

  util_do_ram #(
    .SRC_DATA_WIDTH (DW),
    .DST_DATA_WIDTH (DW),
    .LENGTH_WIDTH (LW)
  ) i_storage (
    .wr_request_enable (wr_request_enable),
    .wr_request_valid (wr_request_valid),
    .wr_request_ready (wr_request_ready),
    .wr_request_length (wr_request_length),
    .wr_response_measured_length (wr_response_measured_length),
    .wr_response_eot (wr_response_eot),
    .rd_request_enable (rd_request_enable),
    .rd_request_valid (rd_request_valid),
    .rd_request_ready (rd_request_ready),
    .rd_request_length (rd_request_length),
    .rd_response_eot (rd_response_eot),
    .s_axis_aclk (data_clk),
    .s_axis_aresetn (resetn),
    .s_axis_ready (wr_axis_ready),
    .s_axis_valid (wr_axis_valid),
    .s_axis_data (wr_axis_data),
    .s_axis_strb (8'hff),
    .s_axis_keep (wr_axis_keep),
    .s_axis_user (1'b0),
    .s_axis_last (wr_axis_last),
    .m_axis_aclk (data_clk),
    .m_axis_aresetn (resetn),
    .m_axis_ready (rd_axis_ready),
    .m_axis_valid (rd_axis_valid),
    .m_axis_data (rd_axis_data),
    .m_axis_strb (),
    .m_axis_keep (rd_axis_keep),
    .m_axis_user (),
    .m_axis_last (rd_axis_last));

endmodule
