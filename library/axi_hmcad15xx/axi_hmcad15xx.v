// ***************************************************************************
// ***************************************************************************
// Copyright (C) 2025-2026 Analog Devices, Inc. All rights reserved.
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

`timescale 1ns / 1ps

module axi_hmcad15xx #(
  parameter   ID = 0,
  parameter   NUM_CHANNELS = 4,
  parameter   FPGA_TECHNOLOGY = 0,
  parameter   IO_DELAY_GROUP = "adc_if_delay_group",
  parameter   IODELAY_CTRL = 0
) (

  input           adc_dovf,
  input           clk_in_p,
  input           clk_in_n,
  input           fclk_p,
  input           fclk_n,
  input   [ 7:0]  data_in_p,
  input   [ 7:0]  data_in_n,

  output          adc_enable_0,
  output          adc_enable_1,
  output          adc_enable_2,
  output          adc_enable_3,

  output          adc_valid,

  output  [127:0] adc_data,

  output          adc_clk,      // Regional clock (BUFR) - for IO-local logic
  output          adc_clk_g,    // Global clock (BUFG) - for BRAM/fabric logic
  output          adc_resetn,

  // delay interface

  input           delay_clk,

  input           s_axi_aclk,
  input           s_axi_aresetn,
  input           s_axi_awvalid,
  input   [15:0]  s_axi_awaddr,
  input   [ 2:0]  s_axi_awprot,
  output          s_axi_awready,
  input           s_axi_wvalid,
  input   [31:0]  s_axi_wdata,
  input   [ 3:0]  s_axi_wstrb,
  output          s_axi_wready,
  output          s_axi_bvalid,
  output  [ 1:0]  s_axi_bresp,
  input           s_axi_bready,
  input           s_axi_arvalid,
  input   [15:0]  s_axi_araddr,
  input   [ 2:0]  s_axi_arprot,
  output          s_axi_arready,
  output          s_axi_rvalid,
  output  [ 1:0]  s_axi_rresp,
  output  [31:0]  s_axi_rdata,
  input           s_axi_rready
);

  localparam DELAY_CTRL_NUM_LANES = 9;
  localparam DELAY_CTRL_DRP_WIDTH = 5;

  // internal signals

  wire  [DELAY_CTRL_DRP_WIDTH*DELAY_CTRL_NUM_LANES-1:0]  up_dwdata;
  wire  [DELAY_CTRL_DRP_WIDTH*DELAY_CTRL_NUM_LANES-1:0]  up_drdata;
  wire  [DELAY_CTRL_NUM_LANES-1:0]                       up_dld;

  // internal registers

  reg  [31:0] up_rdata = 'd0;
  reg         up_rack = 'd0;
  reg         up_wack = 'd0;

  // internal signals

  wire        adc_rst_s;
  wire        up_rstn;
  wire        up_clk;
  wire [13:0] up_waddr_s;
  wire [13:0] up_raddr_s;
  wire        adc_clk_s;
  wire        adc_clk_g_s;  // Global clock from BUFG
  wire        up_wreq_s;
  wire        up_rreq_s;
  wire [31:0] up_wdata_s;

  wire [31:0] up_rdata_s[0:5];

  wire  [5:0] up_rack_s;
  wire  [5:0] up_wack_s;

  wire  [7:0] adc_enable;
  wire  [4:0] adc_num_lanes;
  wire        adc_crc_enable;

  wire        delay_rst;

  wire [31:0] adc_config_ctrl;
  wire [ 7:0] chk_err;
  wire        adc_valid_s;
  wire [127:0] adc_data_s;
  wire        adc_pack_mode;
  wire        adc_pack_valid;
  wire [127:0] adc_pack_data;

  assign up_clk = s_axi_aclk;
  assign up_rstn = s_axi_aresetn;
  assign adc_clk = adc_clk_s;
  assign adc_clk_g = adc_clk_g_s;  // Global clock for BRAM/fabric
  assign adc_resetn = ~adc_rst_s;

  assign adc_enable_0 = adc_enable[0];
  assign adc_enable_1 = adc_enable[1];
  assign adc_enable_2 = adc_enable[2];
  assign adc_enable_3 = adc_enable[3];

  always @(negedge up_rstn or posedge up_clk) begin
    if (up_rstn == 0) begin
      up_rdata <= 'd0;
      up_rack <= 'd0;
      up_wack <= 'd0;
    end else begin
      up_rdata <= up_rdata_s[0] | up_rdata_s[1] | up_rdata_s[2] | up_rdata_s[3] | up_rdata_s[4] | up_rdata_s[5];
      up_rack  <= up_rack_s[0]  | up_rack_s[1]  | up_rack_s[2]  | up_rack_s[3]  | up_rack_s[4]  | up_rack_s[5];
      up_wack  <= up_wack_s[0]  | up_wack_s[1]  | up_wack_s[2]  | up_wack_s[3]  | up_wack_s[4]  | up_wack_s[5];
    end
  end

  // adc channels

  generate
    genvar i;
    for (i = 0; i < NUM_CHANNELS; i=i+1) begin : hmcad15xx_channels
      up_adc_channel #(
        .CHANNEL_ID(i)
      ) i_up_adc_channel (
        .adc_clk (adc_clk_s),
        .adc_rst (adc_rst_s),
        .adc_enable (adc_enable[i]),
        .adc_iqcor_enb (),
        .adc_dcfilt_enb (),
        .adc_dfmt_se (),
        .adc_dfmt_type (),
        .adc_dfmt_enable (),
        .adc_dcfilt_offset (),
        .adc_dcfilt_coeff (),
        .adc_iqcor_coeff_1 (),
        .adc_iqcor_coeff_2 (),
        .adc_pnseq_sel (),
        .adc_data_sel (),
        .adc_pn_err (chk_err[2*i]),    // lane checker, even lane
        .adc_pn_oos (chk_err[2*i+1]),  // lane checker, odd lane
        .adc_or (1'b0),
        .adc_read_data ('d0),
        .adc_status_header(),
        .adc_crc_err(),
        .up_adc_pn_err (),
        .up_adc_pn_oos (),
        .up_adc_or (),
        .up_usr_datatype_be (),
        .up_usr_datatype_signed (),
        .up_usr_datatype_shift (),
        .up_usr_datatype_total_bits (),
        .up_usr_datatype_bits (),
        .up_usr_decimation_m (),
        .up_usr_decimation_n (),
        .adc_usr_datatype_be (1'b0),
        .adc_usr_datatype_signed (1'b1),
        .adc_usr_datatype_shift (8'd0),
        .adc_usr_datatype_total_bits (8'd32),
        .adc_usr_datatype_bits (8'd32),
        .adc_usr_decimation_m (16'd1),
        .adc_usr_decimation_n (16'd1),
        .up_rstn (up_rstn),
        .up_clk (up_clk),
        .up_wreq (up_wreq_s),
        .up_waddr (up_waddr_s),
        .up_wdata (up_wdata_s),
        .up_wack (up_wack_s[i]),
        .up_rreq (up_rreq_s),
        .up_raddr (up_raddr_s),
        .up_rdata (up_rdata_s[i]),
        .up_rack (up_rack_s[i]));
    end
  endgenerate

  // adc interface
  wire             delay_locked;
  wire [7:0]       adc_custom_control;
  wire [1:0]       resolution;
  wire [2:0]       mode;
  wire             precision;
  wire             lvds16;
  wire [7:0]       polarity_mask_s;
  wire [31:0]      adc_config_wr;

  assign resolution      = adc_custom_control[1:0];
  assign mode            = adc_custom_control[4:2];
  assign precision       = adc_custom_control[5];
  assign lvds16          = adc_custom_control[6];
  assign polarity_mask_s = adc_config_wr[7:0];

  axi_hmcad15xx_if  #(
    .FPGA_TECHNOLOGY(FPGA_TECHNOLOGY),
    .IO_DELAY_GROUP(IO_DELAY_GROUP),
    .IODELAY_CTRL(IODELAY_CTRL)
  ) i_axi_hmcad15xx_if (
    .up_clk(up_clk),
    .adc_rst(adc_rst_s),
    .delay_clk(delay_clk),
    .delay_rst(delay_rst),
    .clk_in_p(clk_in_p),
    .clk_in_n(clk_in_n),
    .fclk_p(fclk_p),
    .fclk_n(fclk_n),
    .data_in_p (data_in_p),
    .data_in_n (data_in_n),
    .adc_clk (adc_clk_s),
    .adc_clk_g (adc_clk_g_s),
    .adc_valid (adc_valid_s),
    .adc_data (adc_data_s),
    .resolution(resolution),
    .polarity_mask_s(polarity_mask_s),
    .mode(mode),
    .precision(precision),
    .lvds16(lvds16),
    .chk_pattern(adc_config_ctrl[15:0]),
    .chk_err(chk_err),
    .up_dld(up_dld),
    .up_dwdata(up_dwdata),
    .up_drdata(up_drdata),
    .delay_locked(delay_locked));

  // channel packer
  // Quad channel and precision modes deliver 4 channels x 2 samples per
  // word, util_cpack2 packs only the enabled channels. Single and dual
  // channel modes bypass the packer.

  assign adc_pack_mode = (mode == 3'b100);

  util_cpack2_impl #(
    .NUM_OF_CHANNELS (4),
    .SAMPLES_PER_CHANNEL (2),
    .SAMPLE_DATA_WIDTH (16)
  ) i_cpack (
    .clk (adc_clk_s),
    .reset (adc_rst_s),
    .enable (adc_enable[3:0]),
    .fifo_wr_en ({4{adc_valid_s & adc_pack_mode}}),
    .fifo_wr_overflow (),
    .fifo_wr_data ({adc_data_s[127:112], adc_data_s[ 63:48],
                    adc_data_s[111: 96], adc_data_s[ 47:32],
                    adc_data_s[ 95: 80], adc_data_s[ 31:16],
                    adc_data_s[ 79: 64], adc_data_s[ 15: 0]}),
    .m_axis_ready (1'b1),
    .m_axis_valid (),
    .m_axis_data (),
    .m_axis_keep (),
    .m_axis_last (),
    .packed_fifo_wr_en (adc_pack_valid),
    .packed_fifo_wr_overflow (adc_dovf),
    .packed_fifo_wr_data (adc_pack_data),
    .packed_sync ());

  assign adc_valid = adc_pack_mode ? adc_pack_valid : adc_valid_s;
  assign adc_data  = adc_pack_mode ? adc_pack_data  : adc_data_s;

  // adc up common

  up_adc_common #(
    .ID(ID)
  ) i_up_adc_common (
    .mmcm_rst (),
    .adc_clk (adc_clk_s),
    .adc_rst (adc_rst_s),
    .adc_r1_mode (),
    .adc_ddr_edgesel (),
    .adc_pin_mode (),
    .adc_status ('h00),
    .adc_sync_status (1'b1),
    .adc_status_ovf (adc_dovf),
    .adc_clk_ratio (32'd1),
    .adc_start_code (),
    .adc_sref_sync (),
    .adc_sync (),
    .adc_ext_sync_arm(),
    .adc_ext_sync_disarm(),
    .adc_ext_sync_manual_req(),
    .adc_custom_control(adc_custom_control),
    .adc_sdr_ddr_n(),
    .adc_symb_op(),
    .adc_symb_8_16b(),
    .adc_num_lanes(),
    .adc_crc_enable(),
    .up_pps_rcounter (32'b0),
    .up_pps_status (1'b0),
    .up_pps_irq_mask (),
    .up_adc_ce (),
    .up_status_pn_err (1'b0),
    .up_status_pn_oos (1'b0),
    .up_status_or (1'b0),
    .up_adc_r1_mode(),
    .up_drp_sel (),
    .up_drp_wr (),
    .up_drp_addr (),
    .up_drp_wdata (),
    .up_drp_rdata (32'd0),
    .up_drp_ready (1'd0),
    .up_drp_locked (1'd1),
    .adc_config_wr (adc_config_wr),
    .adc_config_ctrl (adc_config_ctrl),
    .adc_config_rd ('d0),
    .adc_ctrl_status ('d0),
    .up_usr_chanmax_out (),
    .up_usr_chanmax_in (NUM_CHANNELS),
    .up_adc_gpio_in (32'b0),
    .up_adc_gpio_out (),
    .up_rstn (up_rstn),
    .up_clk (up_clk),
    .up_wreq (up_wreq_s),
    .up_waddr (up_waddr_s),
    .up_wdata (up_wdata_s),
    .up_wack (up_wack_s[4]),
    .up_rreq (up_rreq_s),
    .up_raddr (up_raddr_s),
    .up_rdata (up_rdata_s[4]),
    .up_rack (up_rack_s[4]));

 // adc delay control

  up_delay_cntrl #(
    .DATA_WIDTH(DELAY_CTRL_NUM_LANES),
    .DRP_WIDTH(DELAY_CTRL_DRP_WIDTH),
    .BASE_ADDRESS(6'h02)
  ) i_delay_cntrl (
    .core_rst(1'b0),
    .delay_clk(delay_clk),
    .delay_rst(delay_rst),
    .delay_locked(delay_locked),
    .up_dld(up_dld),
    .up_dwdata(up_dwdata),
    .up_drdata(up_drdata),
    .up_rstn(up_rstn),
    .up_clk(up_clk),
    .up_wreq(up_wreq_s),
    .up_waddr(up_waddr_s),
    .up_wdata(up_wdata_s),
    .up_wack(up_wack_s[5]),
    .up_rreq(up_rreq_s),
    .up_raddr(up_raddr_s),
    .up_rdata(up_rdata_s[5]),
    .up_rack(up_rack_s[5]));

  // up bus interface

  up_axi i_up_axi (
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
