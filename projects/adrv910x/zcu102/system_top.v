// ***************************************************************************
// ***************************************************************************
// Copyright (C) 2025 Analog Devices, Inc. All rights reserved.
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

module system_top #(
  // Interface to the device QSPIM port (shared DGPIO pins):
  //   0 - disabled, generic GPIOs
  //   1 - SPI  (PS SPI1: dgpio_0 MOSI, dgpio_1 MISO, dgpio_12 CS, dgpio_13 SCLK)
  //   2 - QSPI (PL AXI Quad SPI: dgpio_0..3 SDIO, dgpio_12 CS, dgpio_13 SCLK)
  parameter P2_IF = 0
) (

  input       [12:0]      gpio_bd_i,
  output      [ 7:0]      gpio_bd_o,

  inout                   iic_scl,
  inout                   iic_sda,

  output                  spi_clk,
  output                  spi_dio,
  input                   spi_do,
  output                  spi_en,

  // Device clock
  input                   fpga_ref_clk_n,
  input                   fpga_ref_clk_p,

  // Device clock passed through 9001
  input                   dev_clk_in,

  // Debug
  // output                  fpga_out_p,
  // output                  fpga_out_n,

  input                   fpga_mcs_in_n,
  input                   fpga_mcs_in_p,
  output                  dev_mcs_fpga_out_n,
  output                  dev_mcs_fpga_out_p,

  inout                   dgpio_0,
  inout                   dgpio_1,
  inout                   dgpio_2,
  inout                   dgpio_3,
  inout                   dgpio_4,
  inout                   dgpio_5,
  inout                   dgpio_6,
  inout                   dgpio_7,
  inout                   dgpio_8,
  inout                   dgpio_9,
  inout                   dgpio_10,
  inout                   dgpio_11,
  inout                   dgpio_12,
  inout                   dgpio_13,
  inout                   dgpio_14,
  inout                   dgpio_15,
  inout                   dgpio_16,
  inout                   dgpio_17,
  inout                   dgpio_18,
  inout                   dgpio_19,

  inout                   gp_int,
  inout                   mode,
  inout                   reset_trx,
  inout                   fpga_io_0,
  inout                   fpga_io_1,
  inout                   fpga_io_2,
  inout                   eprom_a0,
  inout                   eprom_a1,

  input                   rx1_dclk_in_n,
  input                   rx1_dclk_in_p,
  output                  rx1_enable,
  input                   rx1_idata_in_n,
  input                   rx1_idata_in_p,
  input                   rx1_qdata_in_n,
  input                   rx1_qdata_in_p,
  input                   rx1_strobe_in_n,
  input                   rx1_strobe_in_p,

  input                   rx2_dclk_in_n,
  input                   rx2_dclk_in_p,
  output                  rx2_enable,
  input                   rx2_idata_in_n,
  input                   rx2_idata_in_p,
  input                   rx2_qdata_in_n,
  input                   rx2_qdata_in_p,
  input                   rx2_strobe_in_n,
  input                   rx2_strobe_in_p,

  output                  tx1_dclk_out_n,
  output                  tx1_dclk_out_p,
  input                   tx1_dclk_in_n,
  input                   tx1_dclk_in_p,
  output                  tx1_enable,
  output                  tx1_idata_out_n,
  output                  tx1_idata_out_p,
  output                  tx1_qdata_out_n,
  output                  tx1_qdata_out_p,
  output                  tx1_strobe_out_n,
  output                  tx1_strobe_out_p,

  output                  tx1_nb_en,
  inout                   sm_fan_tach,
  input                   vadj_err,
  output                  platform_status,

  inout                   tdd_sync
);

  // internal registers
  reg         [  2:0] mcs_sync_m = 'd0;
  reg                 dev_mcs_fpga_in = 1'b0;

  // internal signals
  wire        [94:0]      gpio_i;
  wire        [94:0]      gpio_o;
  wire        [94:0]      gpio_t;
  wire                    gpio_rx1_enable_in;
  wire                    gpio_rx2_enable_in;
  wire                    gpio_tx1_enable_in;
  wire        [ 2:0]      spi_csn;

  wire        [ 2:0]      spi1_csn;
  wire                    spi1_sclk;
  wire                    spi1_mosi;
  wire                    spi1_miso;

  wire                    qspi_csn_i;
  wire                    qspi_csn_o;
  wire                    qspi_clk_i;
  wire                    qspi_clk_o;
  wire        [ 3:0]      qspi_sdi_i;
  wire        [ 3:0]      qspi_sdo_o;
  wire        [ 3:0]      qspi_sdt_o;

  wire fpga_ref_clk;
  wire fpga_mcs_in;
  wire tdd_sync_loc;
  wire tdd_sync_i;
  wire tdd_sync_cntr;

  // instantiations

  IBUFDS i_ibufgs_fpga_ref_clk (
    .I (fpga_ref_clk_p),
    .IB (fpga_ref_clk_n),
    .O (fpga_ref_clk));

  IBUFDS i_ibufgs_fpga_mcs_in (
    .I (fpga_mcs_in_p),
    .IB (fpga_mcs_in_n),
    .O (fpga_mcs_in));

  OBUFDS i_obufds_dev_mcs_fpga_in (
    .I (dev_mcs_fpga_in),
    .O (dev_mcs_fpga_out_p),
    .OB (dev_mcs_fpga_out_n));

  // multi-chip synchronization
  always @(posedge fpga_ref_clk) begin
    mcs_sync_m <= {mcs_sync_m[1:0], gpio_o[53]};
    dev_mcs_fpga_in <= mcs_sync_m[2] & ~mcs_sync_m[1];
  end

  assign tdd_sync_loc = gpio_o[56];

  // tdd_sync_loc - local sync signal from a GPIO or other source
  // tdd_sync - external sync

  assign tdd_sync_i = tdd_sync_cntr ? tdd_sync_loc : tdd_sync;
  assign tdd_sync = tdd_sync_cntr ? tdd_sync_loc : 1'bz;

  // multi-ssi synchronization
  assign mssi_sync = gpio_o[60];

  assign platform_status = vadj_err;

  // generic GPIOs, always available
  ad_iobuf #(
    .DATA_WIDTH(10)
  ) i_iobuf_gpio_hi (
    .dio_t ({gpio_t[55:46]}),
    .dio_i ({gpio_o[55:46]}),
    .dio_o ({gpio_i[55:46]}),
    .dio_p ({sm_fan_tach,  // 55
             reset_trx,    // 54
             mode,         // 53
             gp_int,       // 52
             dgpio_19,     // 51
             dgpio_18,     // 50
             dgpio_17,     // 49
             dgpio_16,     // 48
             dgpio_15,     // 47
             dgpio_14}));  // 46

  ad_iobuf #(
    .DATA_WIDTH(8)
  ) i_iobuf_gpio_mid (
    .dio_t ({gpio_t[43:36]}),
    .dio_i ({gpio_o[43:36]}),
    .dio_o ({gpio_i[43:36]}),
    .dio_p ({dgpio_11,     // 43
             dgpio_10,     // 42
             dgpio_9,      // 41
             dgpio_8,      // 40
             dgpio_7,      // 39
             dgpio_6,      // 38
             dgpio_5,      // 37
             dgpio_4}));   // 36

  // dgpio_0..3, dgpio_12, dgpio_13 depend on the P2_IF build parameter
  generate
  if (P2_IF == 2) begin : g_p2_qspi

    ad_iobuf #(
      .DATA_WIDTH(4)
    ) i_iobuf_qspi_sdio (
      .dio_t (qspi_sdt_o),
      .dio_i (qspi_sdo_o),
      .dio_o (qspi_sdi_i),
      .dio_p ({dgpio_3, dgpio_2, dgpio_1, dgpio_0}));

    // chip select and clock are always driven by the FPGA
    ad_iobuf #(
      .DATA_WIDTH(1)
    ) i_iobuf_qspi_csn (
      .dio_t (1'b1),
      .dio_i (qspi_csn_o),
      .dio_o (qspi_csn_i),
      .dio_p (dgpio_12));

    ad_iobuf #(
      .DATA_WIDTH(1)
    ) i_iobuf_qspi_clk (
      .dio_t (1'b1),
      .dio_i (qspi_clk_o),
      .dio_o (qspi_clk_i),
      .dio_p (dgpio_13));

    assign gpio_i[35:32] = gpio_o[35:32];
    assign gpio_i[45:44] = gpio_o[45:44];
    assign spi1_miso = 1'b0;

  end else if (P2_IF == 1) begin : g_p2_spi

    ad_iobuf #(
      .DATA_WIDTH(2)
    ) i_iobuf_gpio_p2 (
      .dio_t (gpio_t[35:34]),
      .dio_i (gpio_o[35:34]),
      .dio_o (gpio_i[35:34]),
      .dio_p ({dgpio_3, dgpio_2}));

    assign dgpio_0 = spi1_mosi;
    assign spi1_miso = dgpio_1;
    assign dgpio_12 = spi1_csn[0];
    assign dgpio_13 = spi1_sclk;

    assign gpio_i[33:32] = gpio_o[33:32];
    assign gpio_i[45:44] = gpio_o[45:44];

    assign qspi_csn_i = 1'b0;
    assign qspi_clk_i = 1'b0;
    assign qspi_sdi_i = 4'b0;

  end else begin : g_p2_gpio

    ad_iobuf #(
      .DATA_WIDTH(6)
    ) i_iobuf_gpio_p2 (
      .dio_t ({gpio_t[45:44], gpio_t[35:32]}),
      .dio_i ({gpio_o[45:44], gpio_o[35:32]}),
      .dio_o ({gpio_i[45:44], gpio_i[35:32]}),
      .dio_p ({dgpio_13, dgpio_12, dgpio_3, dgpio_2, dgpio_1, dgpio_0}));

    assign spi1_miso = 1'b0;
    assign qspi_csn_i = 1'b0;
    assign qspi_clk_i = 1'b0;
    assign qspi_sdi_i = 4'b0;

  end
  endgenerate

  assign gpio_rx1_enable_in = gpio_o[57];
  assign gpio_rx2_enable_in = gpio_o[58];
  assign gpio_tx1_enable_in = gpio_o[59];

  assign gpio_i[ 7: 0] = gpio_o[ 7: 0];
  assign gpio_i[20: 8] = gpio_bd_i;
  assign gpio_bd_o = gpio_o[ 7: 0];

  assign gpio_i[61] = vadj_err;
  assign gpio_i[94:62] = gpio_o[94:62];
  assign gpio_i[31:21] = gpio_o[31:21];

  assign spi_en = spi_csn[0];

  system_wrapper i_system_wrapper (
    .ref_clk (fpga_ref_clk),
    .mssi_sync (mssi_sync),

    .tx_output_enable (1'b1),

    .rx1_dclk_in_n (rx1_dclk_in_n),
    .rx1_dclk_in_p (rx1_dclk_in_p),
    .rx1_idata_in_n (rx1_idata_in_n),
    .rx1_idata_in_p (rx1_idata_in_p),
    .rx1_qdata_in_n (rx1_qdata_in_n),
    .rx1_qdata_in_p (rx1_qdata_in_p),
    .rx1_strobe_in_n (rx1_strobe_in_n),
    .rx1_strobe_in_p (rx1_strobe_in_p),

    .rx2_dclk_in_n (rx2_dclk_in_n),
    .rx2_dclk_in_p (rx2_dclk_in_p),
    .rx2_idata_in_n (rx2_idata_in_n),
    .rx2_idata_in_p (rx2_idata_in_p),
    .rx2_qdata_in_n (rx2_qdata_in_n),
    .rx2_qdata_in_p (rx2_qdata_in_p),
    .rx2_strobe_in_n (rx2_strobe_in_n),
    .rx2_strobe_in_p (rx2_strobe_in_p),

    .tx1_dclk_out_n (tx1_dclk_out_n),
    .tx1_dclk_out_p (tx1_dclk_out_p),
    .tx1_dclk_in_n (tx1_dclk_in_n),
    .tx1_dclk_in_p (tx1_dclk_in_p),
    .tx1_idata_out_n (tx1_idata_out_n),
    .tx1_idata_out_p (tx1_idata_out_p),
    .tx1_qdata_out_n (tx1_qdata_out_n),
    .tx1_qdata_out_p (tx1_qdata_out_p),
    .tx1_strobe_out_n (tx1_strobe_out_n),
    .tx1_strobe_out_p (tx1_strobe_out_p),

    .rx1_enable (rx1_enable),
    .rx2_enable (rx2_enable),
    .tx1_enable (tx1_enable),

    .gpio_rx1_enable_in (gpio_rx1_enable_in),
    .gpio_rx2_enable_in (gpio_rx2_enable_in),
    .gpio_tx1_enable_in (gpio_tx1_enable_in),

    .tdd_sync (tdd_sync_i),
    .tdd_sync_cntr (tdd_sync_cntr),

    .gpio_i (gpio_i),
    .gpio_o (gpio_o),
    .gpio_t (gpio_t),
    .spi0_sclk (spi_clk),
    .spi0_csn (spi_csn),
    .spi0_miso (spi_do),
    .spi0_mosi (spi_dio),
    .spi1_sclk (spi1_sclk),
    .spi1_csn (spi1_csn),
    .spi1_miso (spi1_miso),
    .spi1_mosi (spi1_mosi),

    .qspi_csn_o (qspi_csn_o),
    .qspi_csn_i (qspi_csn_i),
    .qspi_clk_o (qspi_clk_o),
    .qspi_clk_i (qspi_clk_i),
    .qspi_sdi0_i (qspi_sdi_i[0]),
    .qspi_sdo0_o (qspi_sdo_o[0]),
    .qspi_sdt0_o (qspi_sdt_o[0]),
    .qspi_sdi1_i (qspi_sdi_i[1]),
    .qspi_sdo1_o (qspi_sdo_o[1]),
    .qspi_sdt1_o (qspi_sdt_o[1]),
    .qspi_sdi2_i (qspi_sdi_i[2]),
    .qspi_sdo2_o (qspi_sdo_o[2]),
    .qspi_sdt2_o (qspi_sdt_o[2]),
    .qspi_sdi3_i (qspi_sdi_i[3]),
    .qspi_sdo3_o (qspi_sdo_o[3]),
    .qspi_sdt3_o (qspi_sdt_o[3]));

endmodule
