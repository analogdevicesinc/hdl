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

module system_top #(
  // Dummy parameter to workaround critical warning
  parameter ETH_PTP = 1
) (

  input            sys_clk,
  input            hps_osc_clk,
  input            sys_resetn,

  output  [3:0]    fpga_led,
  input   [3:0]    fpga_dipsw,
  input   [3:0]    fpga_btn,

  input            emif_hps_ref_clk,
  output           emif_hps_mem_ck_t,
  output           emif_hps_mem_ck_c,
  output [ 16:0]   emif_hps_mem_a,
  output           emif_hps_mem_act_n,
  output [  1:0]   emif_hps_mem_ba,
  output [  1:0]   emif_hps_mem_bg,
  output           emif_hps_mem_cke,
  output           emif_hps_mem_cs_n,
  output           emif_hps_mem_odt,
  output           emif_hps_mem_reset_n,
  output           emif_hps_mem_par,
  input            emif_hps_mem_alert_n,
  input            emif_hps_oct_rzqin,
  inout  [  4:0]   emif_hps_mem_dqs_t,
  inout  [  4:0]   emif_hps_mem_dqs_c,
  inout  [ 39:0]   emif_hps_mem_dq,
  inout  [  4:0]   emif_hps_mem_dbi_n,

  output           hps_sdmmc_clk,
  inout            hps_sdmmc_cmd,
  inout   [ 3:0]   hps_sdmmc_d,

  input            hps_emac_rxclk,
  input            hps_emac_rxctl,
  input   [ 3:0]   hps_emac_rxd,
  output           hps_emac_txclk,
  output           hps_emac_txctl,
  output  [ 3:0]   hps_emac_txd,
  output           hps_emac_pps,
  input            hps_emac_pps_trig,
  output           hps_emac_mdc,
  inout            hps_emac_mdio,

  input            usb31_io_vbus_det,
  input            usb31_io_flt_bar,
  output           usb31_io_usb_ctrl,
  input            usb31_io_usb31_id,
  input            usb31_phy_refclk_p,
  input            usb31_phy_rx_serial_n,
  input            usb31_phy_rx_serial_p,
  output           usb31_phy_tx_serial_n,
  output           usb31_phy_tx_serial_p,

  input            hps_usb_clk,
  input            hps_usb_dir,
  input            hps_usb_nxt,
  output           hps_usb_stp,
  inout   [ 7:0]   hps_usb_d,

  input            hps_uart_rx,
  output           hps_uart_tx,

  inout            hps_i2c_sda,
  inout            hps_i2c_scl,

  input            hps_jtag_tck,
  input            hps_jtag_tms,
  output           hps_jtag_tdo,
  input            hps_jtag_tdi,

  inout            hps_gpio0_io0,
  inout            hps_gpio0_io1,
  inout            hps_gpio0_io11,
  inout            hps_gpio1_io3,
  inout            hps_gpio1_io4,

  // SFP2 (J15), GTS bank 4A CH3
  input            sfp_refclk_p,
  output           sfp_tx_p,
  output           sfp_tx_n,
  input            sfp_rx_p,
  input            sfp_rx_n,
  output           sfp_tx_disable,
  input            sfp_mod_abs,
  input            sfp_tx_fault,
  input            sfp_rx_los,
  output           sfp_rs0,
  output           sfp_rs1,
  inout            sfp_scl,
  inout            sfp_sda,
  output           sfp_refclk_sel
);

  wire  [63:0]  gpio_i;
  wire  [63:0]  gpio_o;
  wire          ninit_done;
  wire          sys_reset_n;
  wire          h2f_reset;
  wire [ 1:0]   usb31_io_usb_ctrl_s;
  wire          pma_cu_clk;
  wire          h2f_warm_reset_req;

  wire          mac_sys_pll_locked;
  wire          mac_rst_n;
  wire          mac_rst_ack_n;
  wire          mac_tx_lanes_stable;
  wire          mac_rx_pcs_ready;
  wire  [63:0]  mac_tx_data;
  wire          mac_tx_valid;
  wire          mac_tx_ready;
  wire          mac_tx_startofpacket;
  wire          mac_tx_endofpacket;
  wire  [ 2:0]  mac_tx_empty;
  wire          mac_tx_error;
  wire  [63:0]  mac_rx_data;
  wire          mac_rx_valid;
  wire          mac_rx_startofpacket;
  wire          mac_rx_endofpacket;
  wire  [ 2:0]  mac_rx_empty;
  wire  [ 5:0]  mac_rx_error;
`ifndef ETH_NO_PTP
  wire  [95:0]  mac_ptp_tx_tod;
  wire          mac_ptp_tx_tod_valid;
  wire  [95:0]  mac_ptp_rx_tod;
  wire          mac_ptp_rx_tod_valid;
  wire          mac_ptp_ts_req;
  wire  [ 7:0]  mac_ptp_fp;
  wire          mac_ptp_ets_valid;
  wire  [95:0]  mac_ptp_ets;
  wire  [ 7:0]  mac_ptp_ets_fp;
  wire  [95:0]  mac_ptp_rx_its;
`endif
  wire          syspll_lock;
  wire          sfp_scl_o;
  wire          sfp_scl_t;
  wire          sfp_sda_o;
  wire          sfp_sda_t;

  assign fpga_led      = gpio_o[3:0];
  assign gpio_i[ 3: 0] = gpio_o[3:0];
  assign gpio_i[ 7: 4] = fpga_dipsw;
  assign gpio_i[11: 8] = fpga_btn;

  // Unused GPIOs
  assign gpio_i[31:12] = gpio_o[31:12];
  assign gpio_i[63:32] = gpio_o[63:32];

  assign sys_reset_n   = sys_resetn & ~h2f_reset & ~ninit_done;

  assign usb31_io_usb_ctrl = usb31_io_usb_ctrl_s[1];

  // RS0/RS1 high: full rate; the refclk mux select low: the Si5332 SFP clock
  assign sfp_rs0 = 1'b1;
  assign sfp_rs1 = 1'b1;
  assign sfp_refclk_sel = 1'b0;
  assign sfp_scl = sfp_scl_t ? 1'bz : sfp_scl_o;
  assign sfp_sda = sfp_sda_t ? 1'bz : sfp_sda_o;

  system_bd i_system_bd (
    .sys_clk_clk                                             (sys_clk),
    .sys_hps_io_hps_osc_clk                                  (hps_osc_clk),

    .sys_rst_reset_n                                         (sys_reset_n),
    .rst_ninit_done                                          (ninit_done),
    .h2f_reset_reset                                         (h2f_reset),

    .f2h_irq1_in_irq                                         ('h0),
    .pr_rom_data_nc_rom_data                                 ('h0),
    .o_pma_cu_clk_clk                                        (pma_cu_clk),

    .hps_emif_mem_0_mem_cke                                  (emif_hps_mem_cke),
    .hps_emif_mem_0_mem_odt                                  (emif_hps_mem_odt),
    .hps_emif_mem_0_mem_cs_n                                 (emif_hps_mem_cs_n),
    .hps_emif_mem_0_mem_a                                    (emif_hps_mem_a),
    .hps_emif_mem_0_mem_ba                                   (emif_hps_mem_ba),
    .hps_emif_mem_0_mem_bg                                   (emif_hps_mem_bg),
    .hps_emif_mem_0_mem_act_n                                (emif_hps_mem_act_n),
    .hps_emif_mem_0_mem_par                                  (emif_hps_mem_par),
    .hps_emif_mem_0_mem_dq                                   (emif_hps_mem_dq),
    .hps_emif_mem_0_mem_dqs_t                                (emif_hps_mem_dqs_t),
    .hps_emif_mem_0_mem_dqs_c                                (emif_hps_mem_dqs_c),
    .hps_emif_mem_0_mem_alert_n                              (emif_hps_mem_alert_n),
    .hps_emif_mem_ck_0_mem_ck_t                              (emif_hps_mem_ck_t),
    .hps_emif_mem_ck_0_mem_ck_c                              (emif_hps_mem_ck_c),
    .hps_emif_mem_reset_n_mem_reset_n                        (emif_hps_mem_reset_n),
    .hps_emif_oct_0_oct_rzqin                                (emif_hps_oct_rzqin),
    .hps_emif_ref_clk_0_clk                                  (emif_hps_ref_clk),
    .hps_emif_mem_0_mem_dbi_n                                (emif_hps_mem_dbi_n),

    .sys_hps_io_sdmmc_data0                                  (hps_sdmmc_d[0]),
    .sys_hps_io_sdmmc_data1                                  (hps_sdmmc_d[1]),
    .sys_hps_io_sdmmc_data2                                  (hps_sdmmc_d[2]),
    .sys_hps_io_sdmmc_data3                                  (hps_sdmmc_d[3]),
    .sys_hps_io_sdmmc_cclk                                   (hps_sdmmc_clk),
    .sys_hps_io_sdmmc_cmd                                    (hps_sdmmc_cmd),

    .sys_hps_io_usb1_clk                                     (hps_usb_clk),
    .sys_hps_io_usb1_stp                                     (hps_usb_stp),
    .sys_hps_io_usb1_dir                                     (hps_usb_dir),
    .sys_hps_io_usb1_nxt                                     (hps_usb_nxt),
    .sys_hps_io_usb1_data0                                   (hps_usb_d[0]),
    .sys_hps_io_usb1_data1                                   (hps_usb_d[1]),
    .sys_hps_io_usb1_data2                                   (hps_usb_d[2]),
    .sys_hps_io_usb1_data3                                   (hps_usb_d[3]),
    .sys_hps_io_usb1_data4                                   (hps_usb_d[4]),
    .sys_hps_io_usb1_data5                                   (hps_usb_d[5]),
    .sys_hps_io_usb1_data6                                   (hps_usb_d[6]),
    .sys_hps_io_usb1_data7                                   (hps_usb_d[7]),

    .sys_hps_io_emac2_tx_clk                                 (hps_emac_txclk),
    .sys_hps_io_emac2_tx_ctl                                 (hps_emac_txctl),
    .sys_hps_io_emac2_rx_clk                                 (hps_emac_rxclk),
    .sys_hps_io_emac2_rx_ctl                                 (hps_emac_rxctl),
    .sys_hps_io_emac2_txd0                                   (hps_emac_txd[0]),
    .sys_hps_io_emac2_txd1                                   (hps_emac_txd[1]),
    .sys_hps_io_emac2_txd2                                   (hps_emac_txd[2]),
    .sys_hps_io_emac2_txd3                                   (hps_emac_txd[3]),
    .sys_hps_io_emac2_rxd0                                   (hps_emac_rxd[0]),
    .sys_hps_io_emac2_rxd1                                   (hps_emac_rxd[1]),
    .sys_hps_io_emac2_rxd2                                   (hps_emac_rxd[2]),
    .sys_hps_io_emac2_rxd3                                   (hps_emac_rxd[3]),
    .sys_hps_io_emac2_pps                                    (hps_emac_pps),
    .sys_hps_io_emac2_pps_trig                               (hps_emac_pps_trig),

    .sys_hps_io_mdio2_mdio                                   (hps_emac_mdio),
    .sys_hps_io_mdio2_mdc                                    (hps_emac_mdc),

    .sys_hps_io_uart0_tx                                     (hps_uart_tx),
    .sys_hps_io_uart0_rx                                     (hps_uart_rx),

    .sys_hps_io_i3c1_sda                                     (hps_i2c_sda),
    .sys_hps_io_i3c1_scl                                     (hps_i2c_scl),

    .sys_hps_io_jtag_tck                                     (hps_jtag_tck),
    .sys_hps_io_jtag_tms                                     (hps_jtag_tms),
    .sys_hps_io_jtag_tdo                                     (hps_jtag_tdo),
    .sys_hps_io_jtag_tdi                                     (hps_jtag_tdi),

    .usb31_io_vbus_det                                       (usb31_io_vbus_det),
    .usb31_io_flt_bar                                        (usb31_io_flt_bar),
    .usb31_io_usb_ctrl                                       (usb31_io_usb_ctrl_s),
    .usb31_io_usb31_id                                       (usb31_io_usb31_id),

    .usb31_phy_pma_cpu_clk_clk                               (pma_cu_clk),
    .usb31_phy_refclk_p_clk                                  (usb31_phy_refclk_p),
    .usb31_phy_rx_serial_n_i_rx_serial_n                     (usb31_phy_rx_serial_n),
    .usb31_phy_rx_serial_p_i_rx_serial_p                     (usb31_phy_rx_serial_p),
    .usb31_phy_tx_serial_n_o_tx_serial_n                     (usb31_phy_tx_serial_n),
    .usb31_phy_tx_serial_p_o_tx_serial_p                     (usb31_phy_tx_serial_p),

    .sys_hps_io_gpio0                                        (hps_gpio0_io0),
    .sys_hps_io_gpio1                                        (hps_gpio0_io1),
    .sys_hps_io_gpio11                                       (hps_gpio0_io11),
    .sys_hps_io_gpio27                                       (hps_gpio1_io3),
    .sys_hps_io_gpio28                                       (hps_gpio1_io4),

    .sys_gpio_bd_in_port                                     (gpio_i[31:0]),
    .sys_gpio_bd_out_port                                    (gpio_o[31:0]),
    .sys_gpio_in_export                                      (gpio_i[63:32]),
    .sys_gpio_out_export                                     (gpio_o[63:32]),

    .sys_spi_MISO                                            (1'b0),
    .sys_spi_MOSI                                            (),
    .sys_spi_SCLK                                            (),
    .sys_spi_SS_n                                            (),

    .h2f_warm_reset_reset_req                                (h2f_warm_reset_req),
    .h2f_warm_reset_reset_ack                                (h2f_warm_reset_req),

    .corundum_systemclk_refclk_xcvr_clk                      (sfp_refclk_p),
    .corundum_systemclk_i_refclk_rdy_data                    (1'b1),
    .corundum_systemclk_o_pll_lock_o_pll_lock                (syspll_lock),
    .corundum_gts_reset_i_src_rs_priority_src_rs_priority    (1'b0),
    .corundum_gts_reset_i_src_rs_refclk_status_bus_refclk_status_bus_out (10'd0),
    .corundum_gts_reset_o_refclk_fail_status_refclk_fail_status (),
    .corundum_gts_reset_o_refclk_on_ack_refclk_on_ack        (),
    .corundum_gts_reset_i_refclk_on_refclk_on                (10'd0),
    .corundum_gts_reset_o_src_rs_refclk_cmd_bus_refclk_cmd_bus_in (),

    .corundum_eth_i_clk_ref_p_clk                            (sfp_refclk_p),
    .corundum_eth_i_syspll_lock_o_pll_lock                   (syspll_lock),
    .corundum_eth_serial_o_tx_serial_data                    (sfp_tx_p),
    .corundum_eth_serial_o_tx_serial_data_n                  (sfp_tx_n),
    .corundum_eth_serial_i_rx_serial_data                    (sfp_rx_p),
    .corundum_eth_serial_i_rx_serial_data_n                  (sfp_rx_n),
    .corundum_eth_i_rst_n_reset_n                            (mac_rst_n),
    .corundum_eth_i_tx_rst_n_reset_n                         (1'b1),
    .corundum_eth_i_rx_rst_n_reset_n                         (1'b1),
    .corundum_eth_reset_status_ports_o_rst_ack_n             (mac_rst_ack_n),
    .corundum_eth_reset_status_ports_o_tx_rst_ack_n          (),
    .corundum_eth_reset_status_ports_o_rx_rst_ack_n          (),
    .corundum_eth_status_ports_1_o_sys_pll_locked            (mac_sys_pll_locked),
    .corundum_eth_clock_status_ports_o_cdr_lock              (),
    .corundum_eth_clock_status_ports_o_tx_pll_locked         (),
    .corundum_eth_clock_status_ports_o_tx_lanes_stable       (mac_tx_lanes_stable),
    .corundum_eth_clock_status_ports_o_rx_pcs_ready          (mac_rx_pcs_ready),
    .corundum_eth_clk_rec_div64_clk                          (),
    .corundum_eth_status_ports_o_rx_block_lock               (),
    .corundum_eth_status_ports_o_local_fault_status          (),
    .corundum_eth_status_ports_o_remote_fault_status         (),
    .corundum_eth_status_ports_i_stats_snapshot              (1'b0),
    .corundum_eth_status_ports_o_rx_hi_ber                   (),
    .corundum_eth_status_ports_o_rx_pcs_fully_aligned        (),

    .corundum_eth_tx_streaming_data                          (mac_tx_data),
    .corundum_eth_tx_streaming_valid                         (mac_tx_valid),
    .corundum_eth_tx_streaming_ready                         (mac_tx_ready),
    .corundum_eth_tx_streaming_startofpacket                 (mac_tx_startofpacket),
    .corundum_eth_tx_streaming_endofpacket                   (mac_tx_endofpacket),
    .corundum_eth_tx_streaming_empty                         (mac_tx_empty),
    .corundum_eth_tx_streaming_error                         (mac_tx_error),
    .corundum_eth_tx_ports_i_tx_skip_crc                     (1'b0),
    .corundum_eth_rx_streaming_data                          (mac_rx_data),
    .corundum_eth_rx_streaming_valid                         (mac_rx_valid),
    .corundum_eth_rx_streaming_startofpacket                 (mac_rx_startofpacket),
    .corundum_eth_rx_streaming_endofpacket                   (mac_rx_endofpacket),
    .corundum_eth_rx_streaming_empty                         (mac_rx_empty),
    .corundum_eth_rx_streaming_error                         (mac_rx_error),
    .corundum_eth_rx_ports_o_rxstatus_data                   (),
    .corundum_eth_rx_ports_o_rxstatus_valid                  (),
    .corundum_eth_pfc_ports_i_tx_pfc                         (8'd0),
    .corundum_eth_pfc_ports_o_rx_pfc                         (),
    .corundum_eth_sfc_ports_i_tx_pause                       (1'b0),
    .corundum_eth_sfc_ports_o_rx_pause                       (),

`ifndef ETH_NO_PTP
    .corundum_eth_ptp_ports_tx_tod_data                      (mac_ptp_tx_tod),
    .corundum_eth_ptp_ports_tx_tod_valid                     (mac_ptp_tx_tod_valid),
    .corundum_eth_ptp_ports_rx_tod_data                      (mac_ptp_rx_tod),
    .corundum_eth_ptp_ports_rx_tod_valid                     (mac_ptp_rx_tod_valid),
    .corundum_eth_ptp_ports_i_ptp_ts_req                     (mac_ptp_ts_req),
    .corundum_eth_ptp_ports_i_ptp_fp                         (mac_ptp_fp),
    .corundum_eth_ptp_ports_o_ptp_ets_valid                  (mac_ptp_ets_valid),
    .corundum_eth_ptp_ports_o_ptp_ets                        (mac_ptp_ets),
    .corundum_eth_ptp_ports_o_ptp_ets_fp                     (mac_ptp_ets_fp),
    .corundum_eth_ptp_ports_o_ptp_rx_its                     (mac_ptp_rx_its),
    .corundum_eth_ptp_ports_i_ptp_ins_ets                    (1'b0),
    .corundum_eth_ptp_ports_i_ptp_ins_cf                     (1'b0),
    .corundum_eth_ptp_ports_i_ptp_zero_csum                  (1'b0),
    .corundum_eth_ptp_ports_i_ptp_update_eb                  (1'b0),
    .corundum_eth_ptp_ports_i_ptp_p2p                        (1'b0),
    .corundum_eth_ptp_ports_i_ptp_asym                       (1'b0),
    .corundum_eth_ptp_ports_i_ptp_asym_sign                  (1'b0),
    .corundum_eth_ptp_ports_i_ptp_asym_p2p_idx               (7'd0),
    .corundum_eth_ptp_ports_i_ptp_ts_offset                  (16'd0),
    .corundum_eth_ptp_ports_i_ptp_cf_offset                  (16'd0),
    .corundum_eth_ptp_ports_i_ptp_csum_offset                (16'd0),
    .corundum_eth_ptp_ports_i_ptp_tx_its                     (96'd0),
    .corundum_eth_ptp_ports_o_tx_ptp_offset_data_valid       (),
    .corundum_eth_ptp_ports_o_rx_ptp_offset_data_valid       (),
    .corundum_eth_ptp_ports_o_tx_ptp_ready                   (),
    .corundum_eth_ptp_ports_o_rx_ptp_ready                   (),
`endif

    .corundum_mac_sys_pll_locked                             (mac_sys_pll_locked),
    .corundum_mac_rst_n                                      (mac_rst_n),
    .corundum_mac_rst_ack_n                                  (mac_rst_ack_n),
    .corundum_mac_tx_lanes_stable                            (mac_tx_lanes_stable),
    .corundum_mac_rx_pcs_ready                               (mac_rx_pcs_ready),
    .corundum_mac_tx_data                                    (mac_tx_data),
    .corundum_mac_tx_valid                                   (mac_tx_valid),
    .corundum_mac_tx_ready                                   (mac_tx_ready),
    .corundum_mac_tx_startofpacket                           (mac_tx_startofpacket),
    .corundum_mac_tx_endofpacket                             (mac_tx_endofpacket),
    .corundum_mac_tx_empty                                   (mac_tx_empty),
    .corundum_mac_tx_error                                   (mac_tx_error),
    .corundum_mac_rx_data                                    (mac_rx_data),
    .corundum_mac_rx_valid                                   (mac_rx_valid),
    .corundum_mac_rx_startofpacket                           (mac_rx_startofpacket),
    .corundum_mac_rx_endofpacket                             (mac_rx_endofpacket),
    .corundum_mac_rx_empty                                   (mac_rx_empty),
    .corundum_mac_rx_error                                   (mac_rx_error),
`ifndef ETH_NO_PTP
    .corundum_mac_ptp_tx_tod                                 (mac_ptp_tx_tod),
    .corundum_mac_ptp_tx_tod_valid                           (mac_ptp_tx_tod_valid),
    .corundum_mac_ptp_rx_tod                                 (mac_ptp_rx_tod),
    .corundum_mac_ptp_rx_tod_valid                           (mac_ptp_rx_tod_valid),
    .corundum_mac_ptp_ts_req                                 (mac_ptp_ts_req),
    .corundum_mac_ptp_fp                                     (mac_ptp_fp),
    .corundum_mac_ptp_ets_valid                              (mac_ptp_ets_valid),
    .corundum_mac_ptp_ets                                    (mac_ptp_ets),
    .corundum_mac_ptp_ets_fp                                 (mac_ptp_ets_fp),
    .corundum_mac_ptp_rx_its                                 (mac_ptp_rx_its),
`endif

    .corundum_sfp_sfp_tx_disable                             (sfp_tx_disable),
    .corundum_sfp_sfp_mod_abs                                (sfp_mod_abs),
    .corundum_sfp_sfp_tx_fault                               (sfp_tx_fault),
    .corundum_sfp_sfp_rx_los                                 (sfp_rx_los),
    .corundum_sfp_scl_i                                      (sfp_scl),
    .corundum_sfp_scl_o                                      (sfp_scl_o),
    .corundum_sfp_scl_t                                      (sfp_scl_t),
    .corundum_sfp_sda_i                                      (sfp_sda),
    .corundum_sfp_sda_o                                      (sfp_sda_o),
    .corundum_sfp_sda_t                                      (sfp_sda_t));

endmodule
