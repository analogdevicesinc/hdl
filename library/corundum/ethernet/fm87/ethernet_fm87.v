// SPDX-License-Identifier: BSD-2-Clause-Views
/*
 * Copyright (c) 2023 The Regents of the University of California
 * Copyright (c) 2026 Analog Devices, Inc. All rights reserved
 */
/*
 * This file adapts a Corundum MQNIC port to the Intel F-Tile Ethernet
 * Hard IP (eth_f). The register blocks follow Corundum's fpga_core.v:
 * https://github.com/ucsdsysnet/corundum/blob/master/fpga/mqnic/KR260/fpga/rtl/fpga_core.v
 */

`timescale 1ns/100ps

module ethernet_fm87 #(
  parameter MAC_DATA_WIDTH = 64,
  parameter MAC_EMPTY_WIDTH = $clog2(MAC_DATA_WIDTH/8),
  parameter TX_TAG_WIDTH = 6,
  parameter PTP_TS_WIDTH = 96,
  parameter PTP_FP_WIDTH = 8,
  parameter AXIS_TX_USER_WIDTH = TX_TAG_WIDTH + 1,
  parameter PTP_TS_ENABLE = 1,
  parameter AXIS_RX_USER_WIDTH = (PTP_TS_ENABLE ? PTP_TS_WIDTH : 0) + 1,
  parameter AXIL_CTRL_DATA_WIDTH = 32,
  parameter AXIL_CTRL_STRB_WIDTH = AXIL_CTRL_DATA_WIDTH/8,
  parameter AXIL_CSR_ADDR_WIDTH = 19
) (
  input                             clk,
  input                             rst,

  // eth_f clocks, reset and status
  input                             mac_tx_clk,
  input                             mac_rx_clk,
  input                             mac_sys_pll_locked,
  output                            mac_rst_n,
  input                             mac_rst_ack_n,
  input                             mac_tx_lanes_stable,
  input                             mac_rx_pcs_ready,

  // eth_f MAC Avalon-ST
  output [MAC_DATA_WIDTH-1:0]       mac_tx_data,
  output                            mac_tx_valid,
  input                             mac_tx_ready,
  output                            mac_tx_startofpacket,
  output                            mac_tx_endofpacket,
  output [MAC_EMPTY_WIDTH-1:0]      mac_tx_empty,
  output                            mac_tx_error,
  input  [MAC_DATA_WIDTH-1:0]       mac_rx_data,
  input                             mac_rx_valid,
  input                             mac_rx_startofpacket,
  input                             mac_rx_endofpacket,
  input  [MAC_EMPTY_WIDTH-1:0]      mac_rx_empty,
  input  [5:0]                      mac_rx_error,

  // eth_f PTP
  output [PTP_TS_WIDTH-1:0]         mac_ptp_tx_tod,
  output                            mac_ptp_tx_tod_valid,
  output [PTP_TS_WIDTH-1:0]         mac_ptp_rx_tod,
  output                            mac_ptp_rx_tod_valid,
  output                            mac_ptp_ts_req,
  output [PTP_FP_WIDTH-1:0]         mac_ptp_fp,
  input                             mac_ptp_ets_valid,
  input  [PTP_TS_WIDTH-1:0]         mac_ptp_ets,
  input  [PTP_FP_WIDTH-1:0]         mac_ptp_ets_fp,
  input  [PTP_TS_WIDTH-1:0]         mac_ptp_rx_its,

  // Corundum port
  output                            eth_tx_clk,
  output                            eth_tx_rst,
  output                            eth_tx_ptp_clk,
  output                            eth_tx_ptp_rst,
  input  [PTP_TS_WIDTH-1:0]         eth_tx_ptp_ts,
  input                             eth_tx_ptp_ts_step,
  output                            eth_rx_clk,
  output                            eth_rx_rst,
  output                            eth_rx_ptp_clk,
  output                            eth_rx_ptp_rst,
  input  [PTP_TS_WIDTH-1:0]         eth_rx_ptp_ts,
  input                             eth_rx_ptp_ts_step,
  input  [MAC_DATA_WIDTH-1:0]       axis_eth_tx_tdata,
  input  [MAC_DATA_WIDTH/8-1:0]     axis_eth_tx_tkeep,
  input                             axis_eth_tx_tvalid,
  output                            axis_eth_tx_tready,
  input                             axis_eth_tx_tlast,
  input  [AXIS_TX_USER_WIDTH-1:0]   axis_eth_tx_tuser,
  output [PTP_TS_WIDTH-1:0]         axis_eth_tx_ptp_ts,
  output [TX_TAG_WIDTH-1:0]         axis_eth_tx_ptp_ts_tag,
  output                            axis_eth_tx_ptp_ts_valid,
  input                             axis_eth_tx_ptp_ts_ready,
  output [MAC_DATA_WIDTH-1:0]       axis_eth_rx_tdata,
  output [MAC_DATA_WIDTH/8-1:0]     axis_eth_rx_tkeep,
  output                            axis_eth_rx_tvalid,
  output                            axis_eth_rx_tlast,
  output [AXIS_RX_USER_WIDTH-1:0]   axis_eth_rx_tuser,
  output                            eth_tx_status,
  output                            eth_rx_status,

  // Corundum ctrl_reg
  input  [AXIL_CSR_ADDR_WIDTH-1:0]  ctrl_reg_wr_addr,
  input  [AXIL_CTRL_DATA_WIDTH-1:0] ctrl_reg_wr_data,
  input  [AXIL_CTRL_STRB_WIDTH-1:0] ctrl_reg_wr_strb,
  input                             ctrl_reg_wr_en,
  output                            ctrl_reg_wr_wait,
  output                            ctrl_reg_wr_ack,
  input  [AXIL_CSR_ADDR_WIDTH-1:0]  ctrl_reg_rd_addr,
  input                             ctrl_reg_rd_en,
  output [AXIL_CTRL_DATA_WIDTH-1:0] ctrl_reg_rd_data,
  output                            ctrl_reg_rd_wait,
  output                            ctrl_reg_rd_ack,

  // QSFP-DD sideband
  output                            qsfp_modsell,
  output                            qsfp_resetl,
  output                            qsfp_lpmode,
  input                             qsfp_modprsl,
  input                             qsfp_intl,
  input                             scl_i,
  output                            scl_o,
  output                            scl_t,
  input                             sda_i,
  output                            sda_o,
  output                            sda_t
);

  localparam RB_BASE_ADDR = 16'h1000;
  localparam RBB = RB_BASE_ADDR & {AXIL_CSR_ADDR_WIDTH{1'b1}};

  wire                        mac_sys_pll_locked_s;
  wire                        mac_rst_ack_n_s;
  reg                         mac_rst_reg = 1'b1;
  wire [MAC_DATA_WIDTH-1:0]   rx_axis_tdata;
  wire [MAC_DATA_WIDTH/8-1:0] rx_axis_tkeep;
  wire                        rx_axis_tvalid;
  wire                        rx_axis_tlast;
  wire                        rx_axis_tuser;
  reg  [PTP_TS_WIDTH-1:0]     tx_tod_reg = {PTP_TS_WIDTH{1'b0}};
  reg                         tx_tod_valid_reg = 1'b0;
  reg  [PTP_TS_WIDTH-1:0]     rx_tod_reg = {PTP_TS_WIDTH{1'b0}};
  reg                         rx_tod_valid_reg = 1'b0;
  wire                        qsfp_modprsl_s;
  wire                        qsfp_intl_s;
  wire                        scl_s;
  wire                        sda_s;

  reg                            ctrl_reg_wr_ack_reg = 1'b0;
  reg [AXIL_CTRL_DATA_WIDTH-1:0] ctrl_reg_rd_data_reg = {AXIL_CTRL_DATA_WIDTH{1'b0}};
  reg                            ctrl_reg_rd_ack_reg = 1'b0;
  reg                            i2c_scl_o_reg = 1'b1;
  reg                            i2c_sda_o_reg = 1'b1;
  reg                            qsfp_reset_reg = 1'b0;
  reg                            qsfp_lpmode_reg = 1'b0;

  sync_signal #(
    .WIDTH(2),
    .N(2)
  ) mac_rst_status_sync (
    .clk(clk),
    .in({mac_sys_pll_locked, mac_rst_ack_n}),
    .out({mac_sys_pll_locked_s, mac_rst_ack_n_s}));

  // UG 683023 Table 34: release i_rst_n only once o_rst_ack_n has asserted
  always @(posedge clk) begin
    if (rst)
      mac_rst_reg <= 1'b1;
    else if (mac_sys_pll_locked_s && !mac_rst_ack_n_s)
      mac_rst_reg <= 1'b0;
  end

  assign mac_rst_n = ~mac_rst_reg;

  sync_reset #(
    .N(4)
  ) tx_rst_sync (
    .clk(mac_tx_clk),
    .rst(rst || !mac_tx_lanes_stable),
    .out(eth_tx_rst));

  sync_reset #(
    .N(4)
  ) rx_rst_sync (
    .clk(mac_rx_clk),
    .rst(rst || !mac_rx_pcs_ready),
    .out(eth_rx_rst));

  sync_signal #(
    .WIDTH(1),
    .N(2)
  ) tx_status_sync (
    .clk(mac_tx_clk),
    .in(mac_tx_lanes_stable),
    .out(eth_tx_status));

  sync_signal #(
    .WIDTH(1),
    .N(2)
  ) rx_status_sync (
    .clk(mac_rx_clk),
    .in(mac_rx_pcs_ready),
    .out(eth_rx_status));

  assign eth_tx_clk = mac_tx_clk;
  assign eth_rx_clk = mac_rx_clk;
  assign eth_tx_ptp_clk = mac_tx_clk;
  assign eth_rx_ptp_clk = mac_rx_clk;
  assign eth_tx_ptp_rst = eth_tx_rst;
  assign eth_rx_ptp_rst = eth_rx_rst;

  // ts_step also pulses for tracking corrections, so tod_valid drops on a
  // real ToD discontinuity only (UG 683023 7.14.1)
  wire        tx_tod_step;
  wire        rx_tod_step;

  corundum_intel_tod_check i_tx_tod_check (
    .clk(mac_tx_clk),
    .rst(eth_tx_rst),
    .tod(eth_tx_ptp_ts),
    .step(tx_tod_step));

  corundum_intel_tod_check i_rx_tod_check (
    .clk(mac_rx_clk),
    .rst(eth_rx_rst),
    .tod(eth_rx_ptp_ts),
    .step(rx_tod_step));

  always @(posedge mac_tx_clk) begin
    tx_tod_reg <= eth_tx_ptp_ts;
    tx_tod_valid_reg <= !tx_tod_step && !eth_tx_rst;
  end

  always @(posedge mac_rx_clk) begin
    rx_tod_reg <= eth_rx_ptp_ts;
    rx_tod_valid_reg <= !rx_tod_step && !eth_rx_rst;
  end

  assign mac_ptp_tx_tod = tx_tod_reg;
  assign mac_ptp_tx_tod_valid = tx_tod_valid_reg;
  assign mac_ptp_rx_tod = rx_tod_reg;
  assign mac_ptp_rx_tod_valid = rx_tod_valid_reg;

  // eth_f returns no 2-step timestamp for frames it pads itself
  wire [MAC_DATA_WIDTH-1:0]     tx_pad_tdata;
  wire [MAC_DATA_WIDTH/8-1:0]   tx_pad_tkeep;
  wire                          tx_pad_tvalid;
  wire                          tx_pad_tready;
  wire                          tx_pad_tlast;
  wire [AXIS_TX_USER_WIDTH-1:0] tx_pad_tuser;

  corundum_intel_tx_pad #(
    .DATA_WIDTH(MAC_DATA_WIDTH),
    .USER_WIDTH(AXIS_TX_USER_WIDTH)
  ) i_tx_pad (
    .clk(eth_tx_clk),
    .rst(eth_tx_rst),
    .s_axis_tdata(axis_eth_tx_tdata),
    .s_axis_tkeep(axis_eth_tx_tkeep),
    .s_axis_tvalid(axis_eth_tx_tvalid),
    .s_axis_tready(axis_eth_tx_tready),
    .s_axis_tlast(axis_eth_tx_tlast),
    .s_axis_tuser(axis_eth_tx_tuser),
    .m_axis_tdata(tx_pad_tdata),
    .m_axis_tkeep(tx_pad_tkeep),
    .m_axis_tvalid(tx_pad_tvalid),
    .m_axis_tready(tx_pad_tready),
    .m_axis_tlast(tx_pad_tlast),
    .m_axis_tuser(tx_pad_tuser));

  axis2avst #(
    .DATA_WIDTH(MAC_DATA_WIDTH),
    .KEEP_WIDTH(MAC_DATA_WIDTH/8),
    .KEEP_ENABLE(1),
    .EMPTY_WIDTH(MAC_EMPTY_WIDTH),
    .BYTE_REVERSE(1)
  ) mac_tx_axis2avst (
    .clk(eth_tx_clk),
    .rst(eth_tx_rst),
    .axis_tdata(tx_pad_tdata),
    .axis_tkeep(tx_pad_tkeep),
    .axis_tvalid(tx_pad_tvalid),
    .axis_tready(tx_pad_tready),
    .axis_tlast(tx_pad_tlast),
    .axis_tuser(tx_pad_tuser[0]),
    .avst_ready(mac_tx_ready),
    .avst_valid(mac_tx_valid),
    .avst_data(mac_tx_data),
    .avst_startofpacket(mac_tx_startofpacket),
    .avst_endofpacket(mac_tx_endofpacket),
    .avst_empty(mac_tx_empty),
    .avst_error(mac_tx_error));

  // with PTP, Corundum takes its TX completions from the MAC timestamps, so
  // every frame requests a 2-step timestamp; without PTP it completes on its own
  assign mac_ptp_ts_req = PTP_TS_ENABLE;
  assign mac_ptp_fp = {{(PTP_FP_WIDTH-TX_TAG_WIDTH){1'b0}}, tx_pad_tuser[1 +: TX_TAG_WIDTH]};

  assign axis_eth_tx_ptp_ts = mac_ptp_ets;
  assign axis_eth_tx_ptp_ts_tag = mac_ptp_ets_fp[TX_TAG_WIDTH-1:0];
  assign axis_eth_tx_ptp_ts_valid = PTP_TS_ENABLE && mac_ptp_ets_valid;

  avst2axis #(
    .DATA_WIDTH(MAC_DATA_WIDTH),
    .KEEP_WIDTH(MAC_DATA_WIDTH/8),
    .KEEP_ENABLE(1),
    .EMPTY_WIDTH(MAC_EMPTY_WIDTH),
    .BYTE_REVERSE(1)
  ) mac_rx_avst2axis (
    .clk(eth_rx_clk),
    .rst(eth_rx_rst),
    .avst_ready(),
    .avst_valid(mac_rx_valid),
    .avst_data(mac_rx_data),
    .avst_startofpacket(mac_rx_startofpacket),
    .avst_endofpacket(mac_rx_endofpacket),
    .avst_empty(mac_rx_empty),
    .avst_error(mac_rx_error != 6'd0),
    .axis_tdata(rx_axis_tdata),
    .axis_tkeep(rx_axis_tkeep),
    .axis_tvalid(rx_axis_tvalid),
    .axis_tready(1'b1),
    .axis_tlast(rx_axis_tlast),
    .axis_tuser(rx_axis_tuser));

  generate
  if (PTP_TS_ENABLE) begin
    mac_ts_insert #(
      .PTP_TS_WIDTH(PTP_TS_WIDTH),
      .DATA_WIDTH(MAC_DATA_WIDTH),
      .KEEP_WIDTH(MAC_DATA_WIDTH/8),
      .S_USER_WIDTH(1),
      .M_USER_WIDTH(AXIS_RX_USER_WIDTH)
    ) mac_ts_insert_inst (
      .clk(eth_rx_clk),
      .rst(eth_rx_rst),
      .ptp_ts(mac_ptp_rx_its),
      .s_axis_tdata(rx_axis_tdata),
      .s_axis_tkeep(rx_axis_tkeep),
      .s_axis_tvalid(rx_axis_tvalid),
      .s_axis_tready(),
      .s_axis_tlast(rx_axis_tlast),
      .s_axis_tuser(rx_axis_tuser),
      .m_axis_tdata(axis_eth_rx_tdata),
      .m_axis_tkeep(axis_eth_rx_tkeep),
      .m_axis_tvalid(axis_eth_rx_tvalid),
      .m_axis_tready(1'b1),
      .m_axis_tlast(axis_eth_rx_tlast),
      .m_axis_tuser(axis_eth_rx_tuser));
  end else begin
    assign axis_eth_rx_tdata = rx_axis_tdata;
    assign axis_eth_rx_tkeep = rx_axis_tkeep;
    assign axis_eth_rx_tvalid = rx_axis_tvalid;
    assign axis_eth_rx_tlast = rx_axis_tlast;
    assign axis_eth_rx_tuser = rx_axis_tuser;
  end
  endgenerate

  sync_signal #(
    .WIDTH(4),
    .N(2)
  ) sideband_sync (
    .clk(clk),
    .in({qsfp_modprsl, qsfp_intl, scl_i, sda_i}),
    .out({qsfp_modprsl_s, qsfp_intl_s, scl_s, sda_s}));

  assign qsfp_modsell = 1'b0;
  assign qsfp_resetl = ~qsfp_reset_reg;
  assign qsfp_lpmode = qsfp_lpmode_reg;
  assign scl_o = i2c_scl_o_reg;
  assign scl_t = i2c_scl_o_reg;
  assign sda_o = i2c_sda_o_reg;
  assign sda_t = i2c_sda_o_reg;

  assign ctrl_reg_wr_wait = 1'b0;
  assign ctrl_reg_wr_ack = ctrl_reg_wr_ack_reg;
  assign ctrl_reg_rd_data = ctrl_reg_rd_data_reg;
  assign ctrl_reg_rd_ack = ctrl_reg_rd_ack_reg;

  // PTP routing delay adjust (UG 683023 4.4.10), patched into the MIF after
  // the fit by corundum_fm87_ptp_adj.tcl. Must be M20K: update_mif cannot
  // reach logic.
  (* ramstyle = "M20K", ram_init_file = "ethernet_fm87_ptp_adj.mif" *)
  reg [31:0] ptp_adj_rom [0:15];
  reg [31:0] ptp_adj_rom_q = 32'd0;
  reg        ptp_adj_rd_pending = 1'b0;

  assign ctrl_reg_rd_wait = ptp_adj_rd_pending;

  wire ptp_adj_rd_sel = ({ctrl_reg_rd_addr >> 6, 6'd0} == RBB+8'h40);

  always @(posedge clk) begin
    ptp_adj_rom_q <= ptp_adj_rom[ctrl_reg_rd_addr[5:2]];
  end

  // register blocks and bit layout as ethernet_k26 (I2C) and ethernet_vcu118 (QSFP GPIO)
  always @(posedge clk) begin
    ctrl_reg_wr_ack_reg <= 1'b0;
    ctrl_reg_rd_data_reg <= {AXIL_CTRL_DATA_WIDTH{1'b0}};
    ctrl_reg_rd_ack_reg <= 1'b0;

    if (ctrl_reg_wr_en && !ctrl_reg_wr_ack_reg) begin
      ctrl_reg_wr_ack_reg <= 1'b1;
      case ({ctrl_reg_wr_addr >> 2, 2'b00})
        // I2C ctrl: control
        RBB+8'h0C: begin
          if (ctrl_reg_wr_strb[0])
            i2c_scl_o_reg <= ctrl_reg_wr_data[1];
          if (ctrl_reg_wr_strb[1])
            i2c_sda_o_reg <= ctrl_reg_wr_data[9];
        end
        // XCVR GPIO: control 0123
        RBB+8'h1C: begin
          if (ctrl_reg_wr_strb[0]) begin
            qsfp_reset_reg <= ctrl_reg_wr_data[4];
            qsfp_lpmode_reg <= ctrl_reg_wr_data[5];
          end
        end
        default: ctrl_reg_wr_ack_reg <= 1'b0;
      endcase
    end

    if (ctrl_reg_rd_en && !ctrl_reg_rd_ack_reg) begin
      ctrl_reg_rd_ack_reg <= 1'b1;
      case ({ctrl_reg_rd_addr >> 2, 2'b00})
        RBB+8'h00: ctrl_reg_rd_data_reg <= 32'h0000C110;       // I2C ctrl: type
        RBB+8'h04: ctrl_reg_rd_data_reg <= 32'h00000100;       // I2C ctrl: version
        RBB+8'h08: ctrl_reg_rd_data_reg <= RB_BASE_ADDR+8'h10; // I2C ctrl: next header
        RBB+8'h0C: begin
          ctrl_reg_rd_data_reg[0] <= scl_s;
          ctrl_reg_rd_data_reg[1] <= i2c_scl_o_reg;
          ctrl_reg_rd_data_reg[8] <= sda_s;
          ctrl_reg_rd_data_reg[9] <= i2c_sda_o_reg;
        end
        RBB+8'h10: ctrl_reg_rd_data_reg <= 32'h0000C101;       // XCVR GPIO: type
        RBB+8'h14: ctrl_reg_rd_data_reg <= 32'h00000100;       // XCVR GPIO: version
        RBB+8'h18: ctrl_reg_rd_data_reg <= RB_BASE_ADDR+8'h20; // XCVR GPIO: next header
        RBB+8'h1C: begin
          ctrl_reg_rd_data_reg[0] <= !qsfp_modprsl_s;
          ctrl_reg_rd_data_reg[1] <= !qsfp_intl_s;
          ctrl_reg_rd_data_reg[4] <= qsfp_reset_reg;
          ctrl_reg_rd_data_reg[5] <= qsfp_lpmode_reg;
        end
        RBB+8'h20: ctrl_reg_rd_data_reg <= 32'h0000C1A0;       // PTP routing adjust: type
        RBB+8'h24: ctrl_reg_rd_data_reg <= 32'h00000100;       // PTP routing adjust: version
        RBB+8'h28: ctrl_reg_rd_data_reg <= 32'd0;              // PTP routing adjust: last block
        default: begin
          ctrl_reg_rd_ack_reg <= 1'b0;
          // the ROM read takes an extra cycle
          if (ptp_adj_rd_sel) begin
            ptp_adj_rd_pending <= !ptp_adj_rd_pending;
            if (ptp_adj_rd_pending) begin
              ctrl_reg_rd_ack_reg <= 1'b1;
              ctrl_reg_rd_data_reg <= ptp_adj_rom_q;
            end
          end
        end
      endcase
    end

    if (rst) begin
      ctrl_reg_wr_ack_reg <= 1'b0;
      ctrl_reg_rd_ack_reg <= 1'b0;
      ptp_adj_rd_pending <= 1'b0;
      i2c_scl_o_reg <= 1'b1;
      i2c_sda_o_reg <= 1'b1;
      qsfp_reset_reg <= 1'b0;
      qsfp_lpmode_reg <= 1'b0;
    end
  end

endmodule
