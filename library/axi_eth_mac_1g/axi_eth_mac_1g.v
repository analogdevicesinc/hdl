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

// Open source 1G ethernet MAC for an external SGMII PCS/PMA. The register map
// is the subset of the Xilinx AXI Ethernet (TEMAC) map that the axienet linux
// driver uses when the core is described with xlnx,eth-hasnobuf.

module axi_eth_mac_1g #(

  parameter   ID = 0,
  parameter   TX_FIFO_DEPTH = 4096,
  parameter   RX_FIFO_DEPTH = 16384,
  parameter   PHY_RESET_WIDTH = 20,
  parameter   PCS_RESET_RETRY_WIDTH = 24
) (

  // gmii interface (pcs/pma side)

  input                   gmii_clk,
  input                   gmii_rst,
  input                   gmii_clk_en,
  output      [ 7:0]      gmii_txd,
  output                  gmii_tx_en,
  output                  gmii_tx_er,
  input       [ 7:0]      gmii_rxd,
  input                   gmii_rx_dv,
  input                   gmii_rx_er,

  output                  speed_is_10_100,
  output                  speed_is_100,
  output                  pcs_reset,

  // mdio (external phy and pcs/pma management)

  output                  mdio_mdc,
  input                   mdio_mdio_i,
  output                  mdio_mdio_o,
  output                  mdio_mdio_t,

  output                  pcs_mdc,
  output                  pcs_mdio_i,
  input                   pcs_mdio_o,
  input                   pcs_mdio_t,

  output                  phy_rst_n,

  // dma resets

  input                   axi_txd_arstn,
  input                   axi_rxd_arstn,

  // tx stream

  input       [31:0]      s_axis_txd_tdata,
  input       [ 3:0]      s_axis_txd_tkeep,
  input                   s_axis_txd_tvalid,
  output                  s_axis_txd_tready,
  input                   s_axis_txd_tlast,

  // rx stream

  output      [31:0]      m_axis_rxd_tdata,
  output      [ 3:0]      m_axis_rxd_tkeep,
  output                  m_axis_rxd_tvalid,
  input                   m_axis_rxd_tready,
  output                  m_axis_rxd_tlast,

  // axi interface

  input                   s_axi_aclk,
  input                   s_axi_aresetn,
  input                   s_axi_awvalid,
  input       [15:0]      s_axi_awaddr,
  input       [ 2:0]      s_axi_awprot,
  output                  s_axi_awready,
  input                   s_axi_wvalid,
  input       [31:0]      s_axi_wdata,
  input       [ 3:0]      s_axi_wstrb,
  output                  s_axi_wready,
  output                  s_axi_bvalid,
  output      [ 1:0]      s_axi_bresp,
  input                   s_axi_bready,
  input                   s_axi_arvalid,
  input       [15:0]      s_axi_araddr,
  input       [ 2:0]      s_axi_arprot,
  output                  s_axi_arready,
  output                  s_axi_rvalid,
  output      [31:0]      s_axi_rdata,
  output      [ 1:0]      s_axi_rresp,
  input                   s_axi_rready
);

  // internal registers

  reg                     up_wack = 'd0;
  reg                     up_rack = 'd0;
  reg         [31:0]      up_rdata = 'd0;
  reg         [31:0]      up_ie = 'd0;
  reg         [31:0]      up_rcw0 = 'd0;
  reg         [31:0]      up_rcw1 = 32'h10000000;
  reg         [31:0]      up_tc = 32'h10000000;
  reg         [31:0]      up_fcc = 'd0;
  reg         [ 1:0]      up_speed = 2'b10;
  reg                     up_mdio_en = 'd0;
  reg         [ 5:0]      up_mdio_div = 6'd24;
  reg         [ 4:0]      up_mdio_phy_addr = 'd0;
  reg         [ 4:0]      up_mdio_reg_addr = 'd0;
  reg         [ 1:0]      up_mdio_op = 'd0;
  reg                     up_mdio_start = 'd0;
  reg         [15:0]      up_mdio_wdata = 'd0;
  reg         [31:0]      up_uaw0 = 'd0;
  reg         [31:0]      up_uaw1 = 'd0;
  reg         [31:0]      up_fmc = 'd0;
  reg         [31:0]      up_af0 = 'd0;
  reg         [31:0]      up_af1 = 'd0;
  reg                     data_rst = 'd1;
  reg         [ 7:0]      pcs_rst_count = 'd0;
  reg         [PCS_RESET_RETRY_WIDTH-1:0] pcs_retry_count = 'd0;
  reg         [PHY_RESET_WIDTH-1:0] phy_rst_count = 'd0;

  (* ASYNC_REG = "TRUE" *)
  reg         [ 1:0]      gmii_tx_en_m = 'd0;
  (* ASYNC_REG = "TRUE" *)
  reg         [ 1:0]      gmii_rx_en_m = 'd0;
  (* ASYNC_REG = "TRUE" *)
  reg         [ 3:0]      gmii_speed_m = 'd0;
  (* ASYNC_REG = "TRUE" *)
  reg         [ 1:0]      gmii_rst_m = 2'b11;

  // internal signals

  wire                    up_clk;
  wire                    up_rstn;
  wire                    up_wreq_s;
  wire        [13:0]      up_waddr_s;
  wire        [31:0]      up_wdata_s;
  wire                    up_rreq_s;
  wire        [13:0]      up_raddr_s;
  wire                    up_mdio_ready_s;
  wire        [15:0]      up_mdio_rdata_s;
  wire                    mdio_bus_s;

  assign up_clk = s_axi_aclk;
  assign up_rstn = s_axi_aresetn;

  // the dma resets clear the data path and the pcs/pma, like the TEMAC does

  always @(posedge up_clk) begin
    data_rst <= ~(up_rstn & axi_txd_arstn & axi_rxd_arstn);
    if ((data_rst == 1'b1) || (pcs_retry_count[PCS_RESET_RETRY_WIDTH-1] == 1'b1)) begin
      pcs_rst_count <= 'd0;
    end else if (pcs_rst_count[7] == 1'b0) begin
      pcs_rst_count <= pcs_rst_count + 1'b1;
    end
  end

  assign pcs_reset = ~pcs_rst_count[7];

  // the lvds pcs/pma comes out of reset only with its reference clock, which
  // the phy may drive only after it is configured (linux does that after the
  // dma reset), so while the pcs/pma stays in reset, reset it again

  always @(posedge up_clk) begin
    gmii_rst_m <= {gmii_rst_m[0], gmii_rst};
    if ((pcs_reset == 1'b1) || (gmii_rst_m[1] == 1'b0)) begin
      pcs_retry_count <= 'd0;
    end else begin
      pcs_retry_count <= pcs_retry_count + 1'b1;
    end
  end

  // the phy is reset only with the processor, so a dma reset does not drop
  // the reference clock configured through mdio

  always @(posedge up_clk) begin
    if (up_rstn == 1'b0) begin
      phy_rst_count <= 'd0;
    end else if (phy_rst_count[PHY_RESET_WIDTH-1] == 1'b0) begin
      phy_rst_count <= phy_rst_count + 1'b1;
    end
  end

  assign phy_rst_n = phy_rst_count[PHY_RESET_WIDTH-1];

  // configuration to the gmii clock domain

  always @(posedge gmii_clk) begin
    gmii_tx_en_m <= {gmii_tx_en_m[0], up_tc[28]};
    gmii_rx_en_m <= {gmii_rx_en_m[0], up_rcw1[28]};
    gmii_speed_m <= {gmii_speed_m[1:0], up_speed};
  end

  assign speed_is_10_100 = ~gmii_speed_m[3];
  assign speed_is_100 = gmii_speed_m[2];

  // mdio, the pcs/pma management interface shares the external bus

  assign mdio_bus_s = mdio_mdio_i & (pcs_mdio_t | pcs_mdio_o);
  assign pcs_mdio_i = mdio_bus_s;
  assign pcs_mdc = mdio_mdc;

  axi_eth_mac_1g_mdio i_mdio (
    .clk (up_clk),
    .resetn (up_rstn),
    .clk_div (up_mdio_div),
    .start (up_mdio_start),
    .op_read (up_mdio_op[1]),
    .phy_addr (up_mdio_phy_addr),
    .reg_addr (up_mdio_reg_addr),
    .wr_data (up_mdio_wdata),
    .rd_data (up_mdio_rdata_s),
    .ready (up_mdio_ready_s),
    .mdc (mdio_mdc),
    .mdio_i (mdio_bus_s),
    .mdio_o (mdio_mdio_o),
    .mdio_t (mdio_mdio_t));

  // mac

  axi_eth_mac_1g_fifo #(
    .TX_FIFO_DEPTH (TX_FIFO_DEPTH),
    .RX_FIFO_DEPTH (RX_FIFO_DEPTH)
  ) i_mac (
    .gmii_clk (gmii_clk),
    .gmii_rst (gmii_rst),
    .gmii_clk_en (gmii_clk_en),
    .gmii_txd (gmii_txd),
    .gmii_tx_en (gmii_tx_en),
    .gmii_tx_er (gmii_tx_er),
    .gmii_rxd (gmii_rxd),
    .gmii_rx_dv (gmii_rx_dv),
    .gmii_rx_er (gmii_rx_er),
    .cfg_tx_enable (gmii_tx_en_m[1]),
    .cfg_rx_enable (gmii_rx_en_m[1]),
    .clk (up_clk),
    .rst (data_rst),
    .s_axis_tdata (s_axis_txd_tdata),
    .s_axis_tkeep (s_axis_txd_tkeep),
    .s_axis_tvalid (s_axis_txd_tvalid),
    .s_axis_tready (s_axis_txd_tready),
    .s_axis_tlast (s_axis_txd_tlast),
    .m_axis_tdata (m_axis_rxd_tdata),
    .m_axis_tkeep (m_axis_rxd_tkeep),
    .m_axis_tvalid (m_axis_rxd_tvalid),
    .m_axis_tready (m_axis_rxd_tready),
    .m_axis_tlast (m_axis_rxd_tlast));

  // processor write interface

  always @(posedge up_clk) begin
    if (up_rstn == 1'b0) begin
      up_wack <= 'd0;
      up_ie <= 'd0;
      up_rcw0 <= 'd0;
      up_rcw1 <= 32'h10000000;
      up_tc <= 32'h10000000;
      up_fcc <= 'd0;
      up_speed <= 2'b10;
      up_mdio_en <= 'd0;
      up_mdio_div <= 6'd24;
      up_mdio_phy_addr <= 'd0;
      up_mdio_reg_addr <= 'd0;
      up_mdio_op <= 'd0;
      up_mdio_start <= 'd0;
      up_mdio_wdata <= 'd0;
      up_uaw0 <= 'd0;
      up_uaw1 <= 'd0;
      up_fmc <= 'd0;
      up_af0 <= 'd0;
      up_af1 <= 'd0;
    end else begin
      up_wack <= up_wreq_s;
      up_mdio_start <= 1'b0;
      if (up_wreq_s == 1'b1) begin
        case (up_waddr_s)
          14'h005: up_ie <= up_wdata_s;
          14'h100: up_rcw0 <= up_wdata_s;
          14'h101: up_rcw1 <= up_wdata_s;
          14'h102: up_tc <= up_wdata_s;
          14'h103: up_fcc <= up_wdata_s;
          14'h104: up_speed <= up_wdata_s[31:30];
          14'h140: begin
            up_mdio_en <= up_wdata_s[6];
            up_mdio_div <= up_wdata_s[5:0];
          end
          14'h141: begin
            up_mdio_phy_addr <= up_wdata_s[28:24];
            up_mdio_reg_addr <= up_wdata_s[20:16];
            up_mdio_op <= up_wdata_s[15:14];
            up_mdio_start <= up_wdata_s[11] & up_mdio_ready_s;
          end
          14'h142: up_mdio_wdata <= up_wdata_s[15:0];
          14'h1c0: up_uaw0 <= up_wdata_s;
          14'h1c1: up_uaw1 <= up_wdata_s;
          14'h1c2: up_fmc <= up_wdata_s;
          14'h1c4: up_af0 <= up_wdata_s;
          14'h1c5: up_af1 <= up_wdata_s;
          default: ;
        endcase
      end
    end
  end

  // processor read interface

  always @(posedge up_clk) begin
    if (up_rstn == 1'b0) begin
      up_rack <= 'd0;
      up_rdata <= 'd0;
    end else begin
      up_rack <= up_rreq_s;
      if (up_rreq_s == 1'b1) begin
        case (up_raddr_s)
          14'h005: up_rdata <= up_ie;
          14'h100: up_rdata <= up_rcw0;
          14'h101: up_rdata <= up_rcw1;
          14'h102: up_rdata <= up_tc;
          14'h103: up_rdata <= up_fcc;
          14'h104: up_rdata <= {up_speed, 2'b01, 28'd0};
          14'h140: up_rdata <= {25'd0, up_mdio_en, up_mdio_div};
          14'h141: up_rdata <= {3'd0, up_mdio_phy_addr, 3'd0, up_mdio_reg_addr,
                                up_mdio_op, 6'd0, up_mdio_ready_s, 7'd0};
          14'h142: up_rdata <= {16'd0, up_mdio_wdata};
          14'h143: up_rdata <= {15'd0, up_mdio_ready_s, up_mdio_rdata_s};
          14'h1c0: up_rdata <= up_uaw0;
          14'h1c1: up_rdata <= up_uaw1;
          14'h1c2: up_rdata <= up_fmc;
          14'h1c4: up_rdata <= up_af0;
          14'h1c5: up_rdata <= up_af1;
          default: up_rdata <= 'd0;
        endcase
      end else begin
        up_rdata <= 'd0;
      end
    end
  end

  up_axi #(
    .AXI_ADDRESS_WIDTH (16)
  ) i_up_axi (
    .up_rstn (up_rstn),
    .up_clk (up_clk),
    .up_axi_awvalid (s_axi_awvalid),
    .up_axi_awaddr (s_axi_awaddr),
    .up_axi_awready (s_axi_awready),
    .up_axi_wvalid (s_axi_wvalid),
    .up_axi_wdata (s_axi_wdata),
    .up_axi_wstrb (s_axi_wstrb),
    .up_axi_wready (s_axi_wready),
    .up_axi_bvalid (s_axi_bvalid),
    .up_axi_bresp (s_axi_bresp),
    .up_axi_bready (s_axi_bready),
    .up_axi_arvalid (s_axi_arvalid),
    .up_axi_araddr (s_axi_araddr),
    .up_axi_arready (s_axi_arready),
    .up_axi_rvalid (s_axi_rvalid),
    .up_axi_rresp (s_axi_rresp),
    .up_axi_rdata (s_axi_rdata),
    .up_axi_rready (s_axi_rready),
    .up_wreq (up_wreq_s),
    .up_waddr (up_waddr_s),
    .up_wdata (up_wdata_s),
    .up_wack (up_wack),
    .up_rreq (up_rreq_s),
    .up_raddr (up_raddr_s),
    .up_rdata (up_rdata),
    .up_rack (up_rack));

endmodule
