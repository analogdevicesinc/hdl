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

// A quad without a Wizard (HAS_WIZARD 0) answers every access with DECERR,
// so that QREG_STATUS.BUSY clears

module util_adxcvr_versal_qm #(
  parameter           HAS_WIZARD = 1
) (
  input               up_clk,
  input               up_rstn,

  input               up_qm_rx_enb,
  input       [15:0]  up_qm_rx_addr,
  input               up_qm_rx_wr,
  input       [31:0]  up_qm_rx_wdata,
  output      [31:0]  up_qm_rx_rdata,
  output              up_qm_rx_ready,
  output              up_qm_rx_slverr,

  input               up_qm_tx_enb,
  input       [15:0]  up_qm_tx_addr,
  input               up_qm_tx_wr,
  input       [31:0]  up_qm_tx_wdata,
  output      [31:0]  up_qm_tx_rdata,
  output              up_qm_tx_ready,
  output              up_qm_tx_slverr,

  output      [17:0]  m_axi_awaddr,
  output              m_axi_awvalid,
  input               m_axi_awready,
  output      [31:0]  m_axi_wdata,
  output              m_axi_wvalid,
  input               m_axi_wready,
  input       [ 1:0]  m_axi_bresp,
  input               m_axi_bvalid,
  output              m_axi_bready,
  output      [17:0]  m_axi_araddr,
  output              m_axi_arvalid,
  input               m_axi_arready,
  input       [31:0]  m_axi_rdata,
  input       [ 1:0]  m_axi_rresp,
  input               m_axi_rvalid,
  output              m_axi_rready
);

  localparam  [1:0] IDLE = 2'd0;
  localparam  [1:0] WRITE = 2'd1;
  localparam  [1:0] READ = 2'd2;
  localparam  [1:0] DONE = 2'd3;

  reg     [ 1:0]  state = IDLE;
  reg             rx_pending = 1'b0;
  reg             tx_pending = 1'b0;
  reg             cur_tx = 1'b0;
  reg     [17:0]  addr = 18'd0;
  reg     [31:0]  wdata = 32'd0;
  reg             awvalid = 1'b0;
  reg             wvalid = 1'b0;
  reg             arvalid = 1'b0;
  reg     [31:0]  rdata = 32'd0;
  reg             slverr = 1'b0;
  reg             rx_ready = 1'b0;
  reg             tx_ready = 1'b0;

  wire            awready;
  wire            wready;
  wire    [ 1:0]  bresp;
  wire            bvalid;
  wire            arready;
  wire    [31:0]  m_rdata;
  wire    [ 1:0]  rresp;
  wire            rvalid;

  assign awready = HAS_WIZARD ? m_axi_awready : 1'b1;
  assign wready = HAS_WIZARD ? m_axi_wready : 1'b1;
  assign bresp = HAS_WIZARD ? m_axi_bresp : 2'b11;
  assign bvalid = HAS_WIZARD ? m_axi_bvalid : 1'b1;
  assign arready = HAS_WIZARD ? m_axi_arready : 1'b1;
  assign m_rdata = HAS_WIZARD ? m_axi_rdata : 32'd0;
  assign rresp = HAS_WIZARD ? m_axi_rresp : 2'b11;
  assign rvalid = HAS_WIZARD ? m_axi_rvalid : 1'b1;

  always @(negedge up_rstn or posedge up_clk) begin
    if (up_rstn == 1'b0) begin
      state <= IDLE;
      rx_pending <= 1'b0;
      tx_pending <= 1'b0;
      cur_tx <= 1'b0;
      addr <= 18'd0;
      wdata <= 32'd0;
      awvalid <= 1'b0;
      wvalid <= 1'b0;
      arvalid <= 1'b0;
      rdata <= 32'd0;
      slverr <= 1'b0;
      rx_ready <= 1'b0;
      tx_ready <= 1'b0;
    end else begin
      rx_ready <= 1'b0;
      tx_ready <= 1'b0;
      if (up_qm_rx_enb == 1'b1) begin
        rx_pending <= 1'b1;
      end
      if (up_qm_tx_enb == 1'b1) begin
        tx_pending <= 1'b1;
      end

      case (state)
        IDLE: begin
          if (rx_pending == 1'b1 || tx_pending == 1'b1) begin
            cur_tx <= ~rx_pending;
            if (rx_pending == 1'b1) begin
              rx_pending <= 1'b0;
              addr <= {up_qm_rx_addr, 2'b00};
              wdata <= up_qm_rx_wdata;
              awvalid <= up_qm_rx_wr;
              wvalid <= up_qm_rx_wr;
              arvalid <= ~up_qm_rx_wr;
              state <= up_qm_rx_wr ? WRITE : READ;
            end else begin
              tx_pending <= 1'b0;
              addr <= {up_qm_tx_addr, 2'b00};
              wdata <= up_qm_tx_wdata;
              awvalid <= up_qm_tx_wr;
              wvalid <= up_qm_tx_wr;
              arvalid <= ~up_qm_tx_wr;
              state <= up_qm_tx_wr ? WRITE : READ;
            end
          end
        end
        WRITE: begin
          if (awvalid == 1'b1 && awready == 1'b1) begin
            awvalid <= 1'b0;
          end
          if (wvalid == 1'b1 && wready == 1'b1) begin
            wvalid <= 1'b0;
          end
          if (bvalid == 1'b1) begin
            rdata <= 32'd0;
            slverr <= (bresp != 2'b00);
            state <= DONE;
          end
        end
        READ: begin
          if (arvalid == 1'b1 && arready == 1'b1) begin
            arvalid <= 1'b0;
          end
          if (rvalid == 1'b1) begin
            rdata <= m_rdata;
            slverr <= (rresp != 2'b00);
            state <= DONE;
          end
        end
        DONE: begin
          rx_ready <= ~cur_tx;
          tx_ready <= cur_tx;
          state <= IDLE;
        end
      endcase
    end
  end

  assign m_axi_awaddr = addr;
  assign m_axi_awvalid = awvalid;
  assign m_axi_wdata = wdata;
  assign m_axi_wvalid = wvalid;
  assign m_axi_bready = (state == WRITE) && ~awvalid && ~wvalid;
  assign m_axi_araddr = addr;
  assign m_axi_arvalid = arvalid;
  assign m_axi_rready = (state == READ) && ~arvalid;

  assign up_qm_rx_rdata = rdata;
  assign up_qm_rx_ready = rx_ready;
  assign up_qm_rx_slverr = slverr;
  assign up_qm_tx_rdata = rdata;
  assign up_qm_tx_ready = tx_ready;
  assign up_qm_tx_slverr = slverr;

endmodule
