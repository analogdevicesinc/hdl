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

// axi_adxcvr (LINK_OWNER_EXT = 1, GTHE4, RX) driving a GTHE4 DRP behavioural
// model through util_adxcvr_aurora, as in an Aurora 64B66B design. The DRP
// model runs on its own clock (DRP_CLK_ASYNC = 1, default) or on up_clk
// (util_adxcvr_aurora_sync_tb).
//
// Checks:
//   - VERSION 17.06.a and the LINK_OWNER_EXT synthesis bit (21);
//   - the loopback register (0x188) reaches the core loopback port;
//   - PRBS select/force-error reach the TX and RX user clock domains, the
//     derived PRBS lock comes back and holds through errors, an RX reset
//     clears it, the sticky PRBS error only takes errors while locked (as
//     RX_PRBS_ERR_CNT), and prbs_active follows the select;
//   - reset done and PLL lock are reported;
//   - an LPM/DFE change reaches gt_rxlpmen and pulses gt_rxdfelpmreset;
//   - RESETN is never written (monitor-only mode), STATUS stays 0, and the
//     DRP, eye scan, PRBS and loopback work regardless;
//   - the eye-scan engine runs a small DFE scan (both UT polarities) through
//     the adapter while channel DRP traffic hits the same DRP port; every
//     channel access returns its own data, the model never sees two
//     outstanding accesses, and the eye_data buffer the engine writes over
//     m_axi holds the expected sample/error counts for every point.

module util_adxcvr_aurora_tb;
  parameter VCD_FILE = "util_adxcvr_aurora_tb.vcd";
  // 1: the core DRP runs on its own clock (the project configuration)
  parameter DRP_CLK_ASYNC = 1;

  `define TIMEOUT 3000000
  `include "../../../common/tb/tb_base.v"

  // eye-scan engine register offsets (GTHE4)

  localparam [9:0] ES_CTRL_ADDR    = 10'h03c;
  localparam [9:0] ES_HOFFSET_ADDR = 10'h04f;
  localparam [9:0] ES_VOFFSET_ADDR = 10'h097;
  localparam [9:0] ES_STATUS_ADDR  = 10'h253;
  localparam [9:0] ES_SCNT_ADDR    = 10'h252;
  localparam [9:0] ES_ECNT_ADDR    = 10'h251;

  wire up_rstn = ~reset;
  wire up_clk = clk;

  reg tx_clk = 1'b0;
  integer force_err_cycles = 0;
  reg rx_clk = 1'b0;
  reg drp_clk_a = 1'b0;
  always #3.1 tx_clk = ~tx_clk;
  always #3.3 rx_clk = ~rx_clk;
  always #13.1 drp_clk_a = ~drp_clk_a;

  wire drp_clk = (DRP_CLK_ASYNC == 1) ? drp_clk_a : up_clk;

  // ---------------------------------------------------------------------
  // axi-lite master
  // ---------------------------------------------------------------------

  reg         s_axi_awvalid = 1'b0;
  reg  [15:0] s_axi_awaddr = 16'd0;
  wire        s_axi_awready;
  reg         s_axi_wvalid = 1'b0;
  reg  [31:0] s_axi_wdata = 32'd0;
  wire        s_axi_wready;
  wire        s_axi_bvalid;
  wire [ 1:0] s_axi_bresp;
  reg         s_axi_arvalid = 1'b0;
  reg  [15:0] s_axi_araddr = 16'd0;
  wire        s_axi_arready;
  wire        s_axi_rvalid;
  wire [ 1:0] s_axi_rresp;
  wire [31:0] s_axi_rdata;

  // only the main process uses the bus; a lock serializes the background
  // DRP traffic process with it
  reg axi_lock = 1'b0;

  task axi_write;
    input [15:0] addr;
    input [31:0] data;
    begin
      while (axi_lock == 1'b1) @(posedge up_clk);
      axi_lock = 1'b1;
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
      axi_lock = 1'b0;
    end
  endtask

  task axi_read;
    input  [15:0] addr;
    output [31:0] data;
    begin
      while (axi_lock == 1'b1) @(posedge up_clk);
      axi_lock = 1'b1;
      @(posedge up_clk);
      s_axi_arvalid <= 1'b1;
      s_axi_araddr <= addr;
      @(posedge up_clk);
      while (!s_axi_arready) @(posedge up_clk);
      s_axi_arvalid <= 1'b0;
      while (!s_axi_rvalid) @(posedge up_clk);
      data = s_axi_rdata;
      @(posedge up_clk);
      axi_lock = 1'b0;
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

  // ---------------------------------------------------------------------
  // eye-scan buffer (m_axi slave)
  // ---------------------------------------------------------------------

  wire        m_axi_awvalid;
  wire [31:0] m_axi_awaddr;
  wire        m_axi_wvalid;
  wire [31:0] m_axi_wdata;
  reg         m_axi_bvalid = 1'b0;
  reg         aw_seen = 1'b0;
  reg         w_seen = 1'b0;
  reg  [31:0] aw_addr = 32'd0;
  reg  [31:0] w_data = 32'd0;
  reg  [31:0] es_mem [0:1023];
  integer     es_writes = 0;

  always @(posedge up_clk) begin
    m_axi_bvalid <= 1'b0;
    if (m_axi_awvalid && !aw_seen) begin
      aw_seen <= 1'b1;
      aw_addr <= m_axi_awaddr;
    end
    if (m_axi_wvalid && !w_seen) begin
      w_seen <= 1'b1;
      w_data <= m_axi_wdata;
    end
    if (aw_seen && w_seen && !m_axi_bvalid) begin
      es_mem[(aw_addr - 32'h1000) >> 2] <= w_data;
      es_writes <= es_writes + 1;
      m_axi_bvalid <= 1'b1;
      aw_seen <= 1'b0;
      w_seen <= 1'b0;
    end
  end

  // ---------------------------------------------------------------------
  // GTHE4 DRP behavioural model
  // ---------------------------------------------------------------------

  wire        gt0_drpen;
  wire        gt0_drpwe;
  wire [ 9:0] gt0_drpaddr;
  wire [15:0] gt0_drpdi;
  reg  [15:0] gt0_drpdo = 16'd0;
  reg         gt0_drprdy = 1'b0;

  reg  [15:0] drp_mem [0:1023];
  reg         drp_busy = 1'b0;
  reg  [ 3:0] drp_wait = 4'd0;
  reg  [ 9:0] drp_addr = 10'd0;
  reg         drp_we = 1'b0;
  reg  [15:0] drp_di = 16'd0;
  reg  [ 7:0] es_timer = 8'd0;
  reg         es_running = 1'b0;
  integer     drp_overlaps = 0;
  integer     drp_accesses = 0;

  // error count encodes the offsets the engine programmed:
  // {hoffset[7:0], ut, voffset magnitude[6:0]}
  wire [15:0] es_ecnt_s = {drp_mem[ES_HOFFSET_ADDR][11:4],
                           drp_mem[ES_VOFFSET_ADDR][9],
                           drp_mem[ES_VOFFSET_ADDR][8:2]};
  wire [15:0] es_scnt_s = 16'h4000 | drp_mem[ES_CTRL_ADDR][4:0];

  integer i;
  initial begin
    for (i = 0; i < 1024; i = i + 1)
      drp_mem[i] = i[15:0] ^ 16'h3c3c;
    drp_mem[ES_STATUS_ADDR] = 16'h0000;
  end

  always @(posedge drp_clk) begin
    gt0_drprdy <= 1'b0;
    gt0_drpdo <= 16'hxxxx;
    if (es_running == 1'b1) begin
      if (es_timer == 8'd0) begin
        drp_mem[ES_STATUS_ADDR] <= 16'h0005;
        drp_mem[ES_SCNT_ADDR] <= es_scnt_s;
        drp_mem[ES_ECNT_ADDR] <= es_ecnt_s;
        es_running <= 1'b0;
      end else begin
        es_timer <= es_timer - 1'b1;
      end
    end
    if (drp_busy == 1'b1) begin
      if (gt0_drpen == 1'b1) begin
        drp_overlaps <= drp_overlaps + 1;
        failed <= 1'b1;
        $display("ERROR: DRP enable while an access is outstanding");
      end
      if (drp_wait == 4'd0) begin
        drp_busy <= 1'b0;
        gt0_drprdy <= 1'b1;
        if (drp_we == 1'b1) begin
          drp_mem[drp_addr] <= drp_di;
          gt0_drpdo <= 16'h0000;
          if (drp_addr == ES_CTRL_ADDR) begin
            if (drp_di[15:10] == 6'd1) begin
              drp_mem[ES_STATUS_ADDR] <= 16'h0001;
              es_running <= 1'b1;
              es_timer <= 8'd20 + ($random & 8'h1f);
            end else begin
              drp_mem[ES_STATUS_ADDR] <= 16'h0000;
            end
          end
        end else begin
          gt0_drpdo <= drp_mem[drp_addr];
        end
      end else begin
        drp_wait <= drp_wait - 1'b1;
      end
    end else if (gt0_drpen == 1'b1) begin
      drp_busy <= 1'b1;
      drp_accesses <= drp_accesses + 1;
      drp_addr <= gt0_drpaddr;
      drp_we <= gt0_drpwe;
      drp_di <= gt0_drpdi;
      drp_wait <= 4'd2 + ($random & 4'h7);
    end
  end

  // ---------------------------------------------------------------------
  // core status model
  // ---------------------------------------------------------------------

  wire [ 2:0] loopback;
  wire        prbs_active;
  wire [ 3:0] gt_txprbssel;
  wire [ 3:0] gt_rxprbssel;
  wire        gt_txprbsforceerr;
  always @(posedge tx_clk) if (gt_txprbsforceerr === 1'b1) force_err_cycles = force_err_cycles + 1;
  wire        gt_rxprbscntreset;
  wire        gt_eyescanreset;
  wire        gt_rxlpmen;
  wire        gt_rxdfelpmreset;
  wire [ 4:0] gt_txdiffctrl;
  wire [ 4:0] gt_txpostcursor;
  wire [ 4:0] gt_txprecursor;
  reg         gt_rxprbserr = 1'b0;
  reg         gt_rxresetdone = 1'b0;
  reg         gt_txresetdone = 1'b0;
  reg         gt_pll_lock = 1'b0;

  // ---------------------------------------------------------------------
  // dut
  // ---------------------------------------------------------------------

  wire        up_cm_enb_0;
  wire [11:0] up_cm_addr_0;
  wire        up_cm_wr_0;
  wire [15:0] up_cm_wdata_0;
  wire [15:0] up_cm_rdata_0;
  wire        up_cm_ready_0;
  wire        up_es_enb_0;
  wire [11:0] up_es_addr_0;
  wire        up_es_wr_0;
  wire        up_es_reset_0;
  wire [15:0] up_es_wdata_0;
  wire [15:0] up_es_rdata_0;
  wire        up_es_ready_0;
  wire        up_ch_pll_locked_0;
  wire        up_ch_rst_0;
  wire        up_ch_user_ready_0;
  wire        up_ch_rst_done_0;
  wire        up_ch_prbsforceerr_0;
  wire [ 3:0] up_ch_prbssel_0;
  wire        up_ch_prbscntreset_0;
  wire        up_ch_prbserr_0;
  wire        up_ch_prbslocked_0;
  wire [ 1:0] up_ch_bufstatus_0;
  wire        up_ch_bufstatus_rst_0;
  wire        up_ch_lpm_dfe_n_0;
  wire [ 2:0] up_ch_rate_0;
  wire [ 1:0] up_ch_sys_clk_sel_0;
  wire [ 2:0] up_ch_out_clk_sel_0;
  wire [ 4:0] up_ch_tx_diffctrl_0;
  wire [ 4:0] up_ch_tx_postcursor_0;
  wire [ 4:0] up_ch_tx_precursor_0;
  wire [ 2:0] up_ch_loopback_0;
  wire        up_ch_enb_0;
  wire [11:0] up_ch_addr_0;
  wire        up_ch_wr_0;
  wire [15:0] up_ch_wdata_0;
  wire [15:0] up_ch_rdata_0;
  wire        up_ch_ready_0;

  axi_adxcvr #(
    .ID (0),
    .NUM_OF_LANES (1),
    .XCVR_TYPE (8),
    .LINK_MODE (2),
    .TX_OR_RX_N (0),
    .QPLL_ENABLE (0),
    .LINK_OWNER_EXT (1),
    .LPM_OR_DFE_N (0)
  ) i_axi_adxcvr (
    .up_cm_enb_0 (up_cm_enb_0),
    .up_cm_addr_0 (up_cm_addr_0),
    .up_cm_wr_0 (up_cm_wr_0),
    .up_cm_wdata_0 (up_cm_wdata_0),
    .up_cm_rdata_0 (up_cm_rdata_0),
    .up_cm_ready_0 (up_cm_ready_0),
    .up_es_enb_0 (up_es_enb_0),
    .up_es_addr_0 (up_es_addr_0),
    .up_es_wr_0 (up_es_wr_0),
    .up_es_reset_0 (up_es_reset_0),
    .up_es_wdata_0 (up_es_wdata_0),
    .up_es_rdata_0 (up_es_rdata_0),
    .up_es_ready_0 (up_es_ready_0),
    .up_ch_pll_locked_0 (up_ch_pll_locked_0),
    .up_ch_rst_0 (up_ch_rst_0),
    .up_ch_user_ready_0 (up_ch_user_ready_0),
    .up_ch_rst_done_0 (up_ch_rst_done_0),
    .up_ch_prbsforceerr_0 (up_ch_prbsforceerr_0),
    .up_ch_prbssel_0 (up_ch_prbssel_0),
    .up_ch_prbscntreset_0 (up_ch_prbscntreset_0),
    .up_ch_prbserr_0 (up_ch_prbserr_0),
    .up_ch_prbslocked_0 (up_ch_prbslocked_0),
    .up_ch_bufstatus_0 (up_ch_bufstatus_0),
    .up_ch_bufstatus_rst_0 (up_ch_bufstatus_rst_0),
    .up_ch_lpm_dfe_n_0 (up_ch_lpm_dfe_n_0),
    .up_ch_rate_0 (up_ch_rate_0),
    .up_ch_sys_clk_sel_0 (up_ch_sys_clk_sel_0),
    .up_ch_out_clk_sel_0 (up_ch_out_clk_sel_0),
    .up_ch_tx_diffctrl_0 (up_ch_tx_diffctrl_0),
    .up_ch_tx_postcursor_0 (up_ch_tx_postcursor_0),
    .up_ch_tx_precursor_0 (up_ch_tx_precursor_0),
    .up_ch_loopback_0 (up_ch_loopback_0),
    .up_ch_enb_0 (up_ch_enb_0),
    .up_ch_addr_0 (up_ch_addr_0),
    .up_ch_wr_0 (up_ch_wr_0),
    .up_ch_wdata_0 (up_ch_wdata_0),
    .up_ch_rdata_0 (up_ch_rdata_0),
    .up_ch_ready_0 (up_ch_ready_0),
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
    .s_axi_rready (1'b1),
    .m_axi_awvalid (m_axi_awvalid),
    .m_axi_awaddr (m_axi_awaddr),
    .m_axi_awprot (),
    .m_axi_awready (1'b1),
    .m_axi_wvalid (m_axi_wvalid),
    .m_axi_wdata (m_axi_wdata),
    .m_axi_wstrb (),
    .m_axi_wready (1'b1),
    .m_axi_bvalid (m_axi_bvalid),
    .m_axi_bresp (2'd0),
    .m_axi_bready (),
    .m_axi_arvalid (),
    .m_axi_araddr (),
    .m_axi_arprot (),
    .m_axi_arready (1'b1),
    .m_axi_rvalid (1'b0),
    .m_axi_rdata (32'd0),
    .m_axi_rresp (2'd0),
    .m_axi_rready ());

  util_adxcvr_aurora #(
    .NUM_OF_LANES (1),
    .XCVR_TYPE (8),
    .DRP_ADDR_WIDTH (10),
    .DRP_CLK_ASYNC (DRP_CLK_ASYNC)
  ) i_adapter (
    .up_rstn (up_rstn),
    .up_clk (up_clk),
    .up_cm_enb_0 (up_cm_enb_0),
    .up_cm_addr_0 (up_cm_addr_0),
    .up_cm_wr_0 (up_cm_wr_0),
    .up_cm_wdata_0 (up_cm_wdata_0),
    .up_cm_rdata_0 (up_cm_rdata_0),
    .up_cm_ready_0 (up_cm_ready_0),
    .up_es_enb_0 (up_es_enb_0),
    .up_es_addr_0 (up_es_addr_0),
    .up_es_wr_0 (up_es_wr_0),
    .up_es_wdata_0 (up_es_wdata_0),
    .up_es_rdata_0 (up_es_rdata_0),
    .up_es_ready_0 (up_es_ready_0),
    .up_es_reset_0 (up_es_reset_0),
    .up_ch_pll_locked_0 (up_ch_pll_locked_0),
    .up_ch_rst_0 (up_ch_rst_0),
    .up_ch_user_ready_0 (up_ch_user_ready_0),
    .up_ch_rst_done_0 (up_ch_rst_done_0),
    .up_ch_prbsforceerr_0 (up_ch_prbsforceerr_0),
    .up_ch_prbssel_0 (up_ch_prbssel_0),
    .up_ch_prbscntreset_0 (up_ch_prbscntreset_0),
    .up_ch_prbserr_0 (up_ch_prbserr_0),
    .up_ch_prbslocked_0 (up_ch_prbslocked_0),
    .up_ch_bufstatus_0 (up_ch_bufstatus_0),
    .up_ch_bufstatus_rst_0 (up_ch_bufstatus_rst_0),
    .up_ch_lpm_dfe_n_0 (up_ch_lpm_dfe_n_0),
    .up_ch_rate_0 (up_ch_rate_0),
    .up_ch_sys_clk_sel_0 (up_ch_sys_clk_sel_0),
    .up_ch_out_clk_sel_0 (up_ch_out_clk_sel_0),
    .up_ch_tx_diffctrl_0 (up_ch_tx_diffctrl_0),
    .up_ch_tx_postcursor_0 (up_ch_tx_postcursor_0),
    .up_ch_tx_precursor_0 (up_ch_tx_precursor_0),
    .up_ch_loopback_0 (up_ch_loopback_0),
    .up_ch_enb_0 (up_ch_enb_0),
    .up_ch_addr_0 (up_ch_addr_0),
    .up_ch_wr_0 (up_ch_wr_0),
    .up_ch_wdata_0 (up_ch_wdata_0),
    .up_ch_rdata_0 (up_ch_rdata_0),
    .up_ch_ready_0 (up_ch_ready_0),
    .tx_clk (tx_clk),
    .rx_clk (rx_clk),
    .drp_clk (drp_clk),
    .gt0_drpen (gt0_drpen),
    .gt0_drpwe (gt0_drpwe),
    .gt0_drpaddr (gt0_drpaddr),
    .gt0_drpdi (gt0_drpdi),
    .gt0_drpdo (gt0_drpdo),
    .gt0_drprdy (gt0_drprdy),
    .loopback (loopback),
    .prbs_active (prbs_active),
    .gt_txprbssel (gt_txprbssel),
    .gt_rxprbssel (gt_rxprbssel),
    .gt_txprbsforceerr (gt_txprbsforceerr),
    .gt_rxprbscntreset (gt_rxprbscntreset),
    .gt_eyescanreset (gt_eyescanreset),
    .gt_rxlpmen (gt_rxlpmen),
    .gt_rxdfelpmreset (gt_rxdfelpmreset),
    .gt_txdiffctrl (gt_txdiffctrl),
    .gt_txpostcursor (gt_txpostcursor),
    .gt_txprecursor (gt_txprecursor),
    .gt_rxprbserr (gt_rxprbserr),
    .gt_rxresetdone (gt_rxresetdone),
    .gt_txresetdone (gt_txresetdone),
    .gt_pll_lock (gt_pll_lock));

  // ---------------------------------------------------------------------
  // channel DRP access through axi_adxcvr (0x060 select, 0x064 control,
  // 0x068 status)
  // ---------------------------------------------------------------------

  task ch_drp;
    input         wr;
    input  [11:0] addr;
    input  [15:0] wdata;
    output [15:0] rdata;
    reg    [31:0] r;
    integer       n;
    begin
      axi_write(16'h0064, {3'd0, wr, addr, wdata});
      r = 32'h00010000;
      n = 0;
      while (r[16] == 1'b1 && n < 1000) begin
        axi_read(16'h0068, r);
        n = n + 1;
      end
      if (r[16] == 1'b1) begin
        $display("ERROR: channel DRP access to %h never completed", addr);
        failed = 1'b1;
      end
      rdata = r[15:0];
    end
  endtask

  // requests that found the DRP port busy and were held by the arbiter

  integer es_held = 0;
  integer ch_held = 0;

  always @(posedge up_clk) begin
    if (up_es_enb_0 && (i_adapter.g_lane[0].g_used.i_lane.i_drp_arb.up_sel_int[2] ||
        up_ch_enb_0))
      es_held <= es_held + 1;
    if (up_ch_enb_0 && (i_adapter.g_lane[0].g_used.i_lane.i_drp_arb.up_sel_int[2] ||
        up_es_enb_0))
      ch_held <= ch_held + 1;
  end

  integer dfelpmreset_cycles = 0;
  always @(posedge up_clk) begin
    if (gt_rxdfelpmreset == 1'b1)
      dfelpmreset_cycles <= dfelpmreset_cycles + 1;
  end

  // ---------------------------------------------------------------------
  // test sequence
  // ---------------------------------------------------------------------

  // scan: v -2..2 step 2, h -4..4 step 4 (12-bit two's complement)
  localparam [7:0]  VMIN = 8'hfe;
  localparam [7:0]  VMAX = 8'h02;
  localparam [7:0]  VSTEP = 8'h02;
  localparam [11:0] HMIN = 12'hffc;
  localparam [11:0] HMAX = 12'h004;
  localparam [11:0] HSTEP = 12'h004;
  localparam [4:0]  PSCALE = 5'h03;
  localparam        POINTS = 3 * 3 * 2;

  reg  [31:0] r;
  reg  [15:0] d;
  reg  [15:0] shadow [0:255];
  integer     ch_ok = 0;
  integer     ch_during_es = 0;
  integer     j;
  integer     p;
  integer     vi;
  integer     hi;
  integer     ut;
  reg  [7:0]  v;
  reg  [11:0] h;
  reg  [31:0] exp;
  reg         es_done;
  reg  [15:0] a;

  initial begin
    @(negedge reset);
    repeat (10) @(posedge up_clk);

    // identification
    axi_read(16'h0000, r); check("VERSION", r, 32'h00110661);
    axi_read(16'h0024, r);
    check("SYNTH LINK_OWNER_EXT", r[21], 1'b1);
    check("SYNTH XCVR_TYPE", r[19:16], 4'd8);
    check("SYNTH TX_OR_RX_N", r[8], 1'b0);
    check("SYNTH NUM_OF_LANES", r[7:0], 8'd1);

    // status from the core
    gt_pll_lock = 1'b1;
    gt_rxresetdone = 1'b1;
    gt_txresetdone = 1'b1;
    repeat (10) @(posedge up_clk);
    check("pll_locked", up_ch_pll_locked_0, 1'b1);
    check("rst_done", up_ch_rst_done_0, 1'b1);
    gt_txresetdone = 1'b0;
    repeat (10) @(posedge up_clk);
    check("rst_done needs rx and tx", up_ch_rst_done_0, 1'b0);
    gt_txresetdone = 1'b1;

    // loopback register
    axi_read(16'h0188, r); check("LOOPBACK reset", r, 32'd0);
    axi_write(16'h0188, 32'hffff_fff2);
    axi_read(16'h0188, r); check("LOOPBACK readback", r, 32'd2);
    check("loopback port", loopback, 3'd2);
    axi_write(16'h0188, 32'd0);
    check("loopback port cleared", loopback, 3'd0);

    // the GT controls the core does not drive by default
    check("rxlpmen (DFE)", gt_rxlpmen, 1'b0);
    check("rxdfelpmreset idle", gt_rxdfelpmreset, 1'b0);

    // LPM/DFE switch: the equalizer reset pulses once per change
    dfelpmreset_cycles = 0;
    axi_write(16'h0020, 32'h0000_1000);
    repeat (40) @(posedge up_clk);
    check("rxlpmen (LPM)", gt_rxlpmen, 1'b1);
    check("rxdfelpmreset cycles (to LPM)", dfelpmreset_cycles, 16);
    dfelpmreset_cycles = 0;
    axi_write(16'h0020, 32'h0000_0000);
    repeat (40) @(posedge up_clk);
    check("rxlpmen (DFE again)", gt_rxlpmen, 1'b0);
    check("rxdfelpmreset cycles (to DFE)", dfelpmreset_cycles, 16);
    check("txdiffctrl", gt_txdiffctrl, 5'd8);

    // common DRP is answered
    axi_write(16'h0040, 32'h0000_00ff);
    axi_write(16'h0044, 32'h1000_0000 | (12'h011 << 16));
    r = 32'h00010000;
    for (j = 0; j < 20 && r[16]; j = j + 1)
      axi_read(16'h0048, r);
    check("cm drp busy", r[16], 1'b0);
    check("cm drp rdata", r[15:0], 16'd0);

    // PRBS
    axi_write(16'h0180, 32'h0000_0105);   // PRBS31, counter reset
    repeat (20) @(posedge up_clk);
    check("gt_txprbssel", gt_txprbssel, 4'd5);
    check("gt_rxprbssel", gt_rxprbssel, 4'd5);
    check("gt_rxprbscntreset", gt_rxprbscntreset, 1'b1);
    axi_write(16'h0180, 32'h0000_0005);
    repeat (20) @(posedge up_clk);
    check("gt_rxprbscntreset released", gt_rxprbscntreset, 1'b0);
    // an error while the checker acquires restarts the lock count, and is
    // not sticky
    repeat (100) @(posedge rx_clk);
    @(posedge rx_clk) gt_rxprbserr <= 1'b1;
    @(posedge rx_clk) gt_rxprbserr <= 1'b0;
    repeat (700) @(posedge rx_clk);
    axi_read(16'h0184, r);
    check("prbs not locked yet", r[8:0], 9'h000);
    repeat (400) @(posedge rx_clk);
    repeat (50) @(posedge up_clk);
    axi_read(16'h0184, r);
    check("prbs locked, no error", r[8:0], 9'h001);
    @(posedge rx_clk) gt_rxprbserr <= 1'b1;
    @(posedge rx_clk) gt_rxprbserr <= 1'b0;
    // the lane status goes through the 32-stage mstatus daisy chain
    repeat (50) @(posedge up_clk);
    axi_read(16'h0184, r);
    check("prbs error sticky, lock held", r[8:0], 9'h101);
    // force error: one tx_clk cycle per rising edge of the bit, however
    // long software leaves it set
    force_err_cycles = 0;
    axi_write(16'h0180, 32'h0001_0005);
    repeat (20) @(posedge up_clk);
    axi_write(16'h0180, 32'h0001_0005);
    repeat (20) @(posedge up_clk);
    check("gt_txprbsforceerr one cycle", force_err_cycles, 1);
    axi_write(16'h0180, 32'h0000_0005);
    repeat (5) @(posedge up_clk);
    axi_write(16'h0180, 32'h0001_0005);
    repeat (20) @(posedge up_clk);
    check("gt_txprbsforceerr second edge", force_err_cycles, 2);
    axi_write(16'h0180, 32'h0000_0105);
    repeat (50) @(posedge up_clk);
    axi_read(16'h0184, r);
    check("prbs error and lock cleared", r[8:0], 9'h000);
    check("prbs_active", prbs_active, 1'b1);
    // an RX reset clears the lock; the errors while the checker acquires
    // again are not sticky
    axi_write(16'h0180, 32'h0000_0005);
    repeat (1100) @(posedge rx_clk);
    repeat (50) @(posedge up_clk);
    axi_read(16'h0184, r);
    check("prbs locked before rx reset", r[8:0], 9'h001);
    gt_rxresetdone = 1'b0;
    repeat (20) @(posedge rx_clk);
    gt_rxresetdone = 1'b1;
    @(posedge rx_clk) gt_rxprbserr <= 1'b1;
    @(posedge rx_clk) gt_rxprbserr <= 1'b0;
    repeat (50) @(posedge up_clk);
    axi_read(16'h0184, r);
    check("prbs lock cleared by rx reset", r[8:0], 9'h000);
    repeat (1100) @(posedge rx_clk);
    repeat (50) @(posedge up_clk);
    axi_read(16'h0184, r);
    check("prbs locked after rx reset, no error", r[8:0], 9'h001);
    axi_write(16'h0180, 32'h0000_0000);
    repeat (5) @(posedge up_clk);
    check("prbs_active off", prbs_active, 1'b0);

    // eye-scan reset
    axi_write(16'h00bc, 32'h0000_0001);
    check("gt_eyescanreset", gt_eyescanreset, 1'b1);
    axi_write(16'h00bc, 32'h0000_0000);
    check("gt_eyescanreset released", gt_eyescanreset, 1'b0);

    // channel DRP alone
    axi_write(16'h0060, 32'h0000_00ff);
    for (j = 0; j < 16; j = j + 1) begin
      shadow[j] = $random;
      ch_drp(1'b1, 12'h100 + j, shadow[j], d);
    end
    for (j = 0; j < 16; j = j + 1) begin
      ch_drp(1'b0, 12'h100 + j, 16'd0, d);
      check("ch drp readback", d, shadow[j]);
    end

    // eye scan with concurrent channel DRP traffic
    axi_write(16'h0080, 32'h0000_00ff);
    axi_write(16'h00a4, {27'd0, PSCALE});
    axi_write(16'h00a8, {6'd0, 2'd1, VSTEP, VMAX, VMIN});
    axi_write(16'h00ac, {4'd0, HMAX, 4'd0, HMIN});
    axi_write(16'h00b0, {20'd0, HSTEP});
    axi_write(16'h00b4, 32'h0000_1000);
    axi_write(16'h00a0, 32'h0000_0001);

    es_done = 1'b0;
    j = 0;
    while (es_done == 1'b0 && j < 2000) begin
      a = 12'h100 + (j & 8'hff);
      shadow[j & 8'hff] = $random;
      ch_drp(1'b1, a, shadow[j & 8'hff], d);
      ch_drp(1'b0, a, 16'd0, d);
      if (d === shadow[j & 8'hff]) begin
        ch_ok = ch_ok + 1;
      end else begin
        failed = 1'b1;
        $display("ERROR: ch drp %h read %h, expected %h", a, d, shadow[j & 8'hff]);
      end
      ch_during_es = ch_during_es + 1;
      axi_read(16'h00a0, r);
      es_done = ~r[0];
      j = j + 1;
    end
    check("es finished", es_done, 1'b1);
    axi_read(16'h00b8, r);
    check("es status (no AXI error)", r[0], 1'b0);
    check("es points written", es_writes, POINTS);

    // expected buffer: v outer, h inner, UT 0 then 1 for every h (DFE)
    p = 0;
    for (vi = 0; vi < 3; vi = vi + 1) begin
      v = VMIN + vi * VSTEP;
      for (hi = 0; hi < 3; hi = hi + 1) begin
        h = HMIN + hi * HSTEP;
        for (ut = 0; ut < 2; ut = ut + 1) begin
          exp[31:16] = 16'h4000 | PSCALE;
          exp[15:8] = h[7:0];
          exp[7] = ut;
          // the engine writes the magnitude for negative offsets
          exp[6:0] = v[7] ? (~v + 1'b1) : v[6:0];
          check("es point", es_mem[p], exp);
          p = p + 1;
        end
      end
    end

    $display("channel DRP accesses during the scan: %0d (%0d read back)",
      ch_during_es, ch_ok);
    // RESETN was never written: monitor-only mode works with the link reset
    // and STATUS left at 0
    axi_read(16'h0010, r); check("RESETN never written", r & 32'h1, 32'd0);
    axi_read(16'h0014, r); check("STATUS stays 0", r & 32'h1, 32'd0);

    $display("DRP accesses at the model: %0d, overlaps: %0d",
      drp_accesses, drp_overlaps);
    $display("requests held while the port was busy: es %0d, ch %0d",
      es_held, ch_held);
    if (es_held == 0 || ch_held == 0) begin
      $display("ERROR: the scan did not exercise DRP contention");
      failed = 1'b1;
    end
    if (ch_during_es < 40 || ch_ok != ch_during_es) begin
      $display("ERROR: too little concurrent channel traffic");
      failed = 1'b1;
    end
  end

endmodule
