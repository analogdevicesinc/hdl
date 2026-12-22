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
  // Dummy parameters to workaround critical warning
  parameter ETH_FEC = 0,
  parameter ETH_PTP = 1,

  parameter ETH_RATE = 10,
  parameter LANES = (ETH_RATE == 100 || ETH_RATE == 40) ? 4 : 1,
  parameter MAC_DATA_WIDTH = ETH_RATE == 100 ? 512 : ETH_RATE == 40 ? 128 : 64,
  parameter MAC_EMPTY_WIDTH = ETH_RATE == 100 ? 6 : ETH_RATE == 40 ? 4 : 3
) (

  // clock and resets
  input            sys_clk,
  input            hps_io_ref_clk,
  input            sys_resetn,

  // board gpio
  input   [12:0]   fpga_gpio,
  input            fpga_sgpio_sync,
  input            fpga_sgpio_clk,
  input            fpga_sgpi,
  output           fpga_sgpo,

  // hps-emif
  input            emif_hps_pll_ref_clk,
  output           emif_hps_mem_clk_p,
  output           emif_hps_mem_clk_n,
  output  [16:0]   emif_hps_mem_a,
  output  [ 1:0]   emif_hps_mem_ba,
  output           emif_hps_mem_bg,
  output           emif_hps_mem_cke,
  output           emif_hps_mem_cs_n,
  output           emif_hps_mem_odt,
  output           emif_hps_mem_reset_n,
  output           emif_hps_mem_act_n,
  output           emif_hps_mem_par,
  input            emif_hps_mem_alert_n,
  inout   [ 8:0]   emif_hps_mem_dqs_p,
  inout   [ 8:0]   emif_hps_mem_dqs_n,
  inout   [ 8:0]   emif_hps_mem_dbi_n,
  inout   [71:0]   emif_hps_mem_dq,
  input            emif_hps_oct_rzq,

  // hps-emac
  input            hps_emac_rxclk,
  input            hps_emac_rxctl,
  input   [ 3:0]   hps_emac_rxd,
  output           hps_emac_txclk,
  output           hps_emac_txctl,
  output  [ 3:0]   hps_emac_txd,
  output           hps_emac_mdc,
  inout            hps_emac_mdio,

  // hps-sdio
  output           hps_sdio_clk,
  inout            hps_sdio_cmd,
  inout   [ 3:0]   hps_sdio_d,

  // hps-usb
  input            hps_usb_clk,
  input            hps_usb_dir,
  input            hps_usb_nxt,
  output           hps_usb_stp,
  inout   [ 7:0]   hps_usb_d,

  // hps-uart
  input            hps_uart_rx,
  output           hps_uart_tx,

  // hps-i2c
  inout            hps_i2c_sda,
  inout            hps_i2c_scl,

  // hps-jtag
  input            hps_jtag_tck,
  input            hps_jtag_tms,
  output           hps_jtag_tdo,
  input            hps_jtag_tdi,

  // hps-OOBE daughter card peripherals
  inout            hps_gpio_eth_irq,
  inout            hps_gpio_usb_oci,
  inout   [ 1:0]   hps_gpio_btn,
  inout   [ 2:0]   hps_gpio_led,

  // qsfp-dd 0, lanes 0 to LANES-1
  input                qsfp_refclk_p,
  output [LANES-1:0]   qsfp_tx_p,
  output [LANES-1:0]   qsfp_tx_n,
  input  [LANES-1:0]   qsfp_rx_p,
  input  [LANES-1:0]   qsfp_rx_n,

  output           qsfp_modsell,
  output           qsfp_resetl,
  output           qsfp_lpmode,
  input            qsfp_modprsl,
  input            qsfp_intl,
  inout            qsfp_scl,
  inout            qsfp_sda
);

  // internal signals
  wire  [63:0]  gpio_i;
  wire  [63:0]  gpio_o;
  wire  [ 7:0]  fpga_dipsw;
  wire  [ 7:0]  fpga_led;
  wire          nconf_done;
  wire          ninit_done;
  wire          sys_reset_n;
  wire          h2f_reset;
  wire  [43:0]  stm_hw_events;

  wire          mac_sys_pll_locked;
  wire          mac_rst_n;
  wire          mac_rst_ack_n;
  wire          mac_tx_pll_locked;
  wire          mac_tx_lanes_stable;
  wire          mac_rx_pcs_ready;
  wire  [MAC_DATA_WIDTH-1:0]  mac_tx_data;
  wire          mac_tx_valid;
  wire          mac_tx_ready;
  wire          mac_tx_startofpacket;
  wire          mac_tx_endofpacket;
  wire  [MAC_EMPTY_WIDTH-1:0] mac_tx_empty;
  wire          mac_tx_error;
  wire  [MAC_DATA_WIDTH-1:0]  mac_rx_data;
  wire          mac_rx_valid;
  wire          mac_rx_startofpacket;
  wire          mac_rx_endofpacket;
  wire  [MAC_EMPTY_WIDTH-1:0] mac_rx_empty;
  wire  [ 5:0]  mac_rx_error;
  wire          eth_clk_pll_out;
  wire          eth_clk_pll_in;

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

  wire          ptp_adpt_clk;
  wire          ptp_adpt_rst_n;
  wire          ptp_link;
`endif

  wire          qsfp_scl_o;
  wire          qsfp_scl_t;
  wire          qsfp_sda_o;
  wire          qsfp_sda_t;

  // Board GPIOs
  assign fpga_led      = gpio_o[7:0];
  assign gpio_i[ 7: 0] = gpio_o[7:0];
  assign gpio_i[15: 8] = fpga_dipsw;
  assign gpio_i[17:16] = fpga_gpio[ 1:0]; // push buttons
  assign gpio_i[28:18] = fpga_gpio[12:2];

  // Unused GPIOs
  assign gpio_i[31:29] = gpio_o[31:29];
  assign gpio_i[63:32] = gpio_o[63:32];

  assign sys_reset_n   = sys_resetn & ~h2f_reset & ~ninit_done;
  assign stm_hw_events = {14'b0, fpga_led, fpga_dipsw, fpga_gpio[1:0]};

  assign qsfp_scl = qsfp_scl_t ? 1'bz : qsfp_scl_o;
  assign qsfp_sda = qsfp_sda_t ? 1'bz : qsfp_sda_o;

`ifdef ETH_NO_PTP
  assign eth_clk_pll_in = eth_clk_pll_out;
`else
  assign eth_clk_pll_in = ptp_adpt_clk;

  // One PTP tile adapter per F-tile. Its o_clk_pll (402.83 MHz) clocks both
  // the adapter and eth_f.i_clk_pll; its reset is o_tx_pll_locked
  // synchronised to that clock (Intel eth_f example design).
  sync_bits #(
    .NUM_OF_BITS (1),
    .ASYNC_CLK (1)
  ) i_ptp_adpt_rst_sync (
    .in_bits (mac_tx_pll_locked),
    .out_clk (ptp_adpt_clk),
    .out_resetn (1'b1),
    .out_bits (ptp_adpt_rst_n));

  eth_ptp_adpt_f i_ptp_adpt (
    .o_clk_pll                          (ptp_adpt_clk),
    .i_sys_clk                          (ptp_adpt_clk),
    .i_rst_n                            (ptp_adpt_rst_n),
    .i_reconfig_clk                     (sys_clk),
    .i_reconfig_reset                   (~sys_reset_n),
    .i_reconfig_ptp_asym_addr           (17'd0),
    .i_reconfig_ptp_asym_byteenable     (4'd0),
    .i_reconfig_ptp_asym_write          (1'b0),
    .i_reconfig_ptp_asym_writedata      (32'd0),
    .i_reconfig_ptp_asym_read           (1'b0),
    .o_reconfig_ptp_asym_readdata       (),
    .o_reconfig_ptp_asym_readdata_valid (),
    .o_reconfig_ptp_asym_waitrequest    (),
    .i_reconfig_ptp_p2p_addr            (17'd0),
    .i_reconfig_ptp_p2p_byteenable      (4'd0),
    .i_reconfig_ptp_p2p_write           (1'b0),
    .i_reconfig_ptp_p2p_writedata       (32'd0),
    .i_reconfig_ptp_p2p_read            (1'b0),
    .o_reconfig_ptp_p2p_readdata        (),
    .o_reconfig_ptp_p2p_readdata_valid  (),
    .o_reconfig_ptp_p2p_waitrequest     (),
    .ptp_link                           (ptp_link));
`endif

  gpio_slave i_gpio_slave (
    .reset_n (sys_reset_n),
    .clk     (fpga_sgpio_clk),
    .sync    (fpga_sgpio_sync),
    .miso    (fpga_sgpo),
    .mosi    (fpga_sgpi),
    .leds    (fpga_led),
    .dipsw   (fpga_dipsw));

  system_bd i_system_bd (
    .sys_clk_clk            (sys_clk),
    .sys_hps_io_hps_osc_clk (hps_io_ref_clk),

    .sys_rst_reset_n      (sys_reset_n),
    .rst_ninit_done       (ninit_done),
    .sys_gpio_bd_in_port  (gpio_i[31: 0]),
    .sys_gpio_bd_out_port (gpio_o[31: 0]),
    .sys_gpio_in_export   (gpio_i[63:32]),
    .sys_gpio_out_export  (gpio_o[63:32]),

    .emif_hps_ddr_mem_ck      (emif_hps_mem_clk_p),
    .emif_hps_ddr_mem_ck_n    (emif_hps_mem_clk_n),
    .emif_hps_ddr_mem_a       (emif_hps_mem_a),
    .emif_hps_ddr_mem_act_n   (emif_hps_mem_act_n),
    .emif_hps_ddr_mem_ba      (emif_hps_mem_ba),
    .emif_hps_ddr_mem_bg      (emif_hps_mem_bg),
    .emif_hps_ddr_mem_cke     (emif_hps_mem_cke),
    .emif_hps_ddr_mem_cs_n    (emif_hps_mem_cs_n),
    .emif_hps_ddr_mem_odt     (emif_hps_mem_odt),
    .emif_hps_ddr_mem_reset_n (emif_hps_mem_reset_n),
    .emif_hps_ddr_mem_par     (emif_hps_mem_par),
    .emif_hps_ddr_mem_alert_n (emif_hps_mem_alert_n),
    .emif_hps_ddr_mem_dqs     (emif_hps_mem_dqs_p),
    .emif_hps_ddr_mem_dqs_n   (emif_hps_mem_dqs_n),
    .emif_hps_ddr_mem_dq      (emif_hps_mem_dq),
    .emif_hps_ddr_mem_dbi_n   (emif_hps_mem_dbi_n),
    .emif_hps_oct_rzqin       (emif_hps_oct_rzq),
    .emif_hps_pll_ref_clk     (emif_hps_pll_ref_clk),

    .sys_hps_io_EMAC0_TX_CLK (hps_emac_txclk),
    .sys_hps_io_EMAC0_TX_CTL (hps_emac_txctl),
    .sys_hps_io_EMAC0_TXD0   (hps_emac_txd[0]),
    .sys_hps_io_EMAC0_TXD1   (hps_emac_txd[1]),
    .sys_hps_io_EMAC0_TXD2   (hps_emac_txd[2]),
    .sys_hps_io_EMAC0_TXD3   (hps_emac_txd[3]),
    .sys_hps_io_EMAC0_RX_CLK (hps_emac_rxclk),
    .sys_hps_io_EMAC0_RX_CTL (hps_emac_rxctl),
    .sys_hps_io_EMAC0_RXD0   (hps_emac_rxd[0]),
    .sys_hps_io_EMAC0_RXD1   (hps_emac_rxd[1]),
    .sys_hps_io_EMAC0_RXD2   (hps_emac_rxd[2]),
    .sys_hps_io_EMAC0_RXD3   (hps_emac_rxd[3]),
    .sys_hps_io_EMAC0_MDIO   (hps_emac_mdio),
    .sys_hps_io_EMAC0_MDC    (hps_emac_mdc),

    .sys_hps_io_SDMMC_CCLK (hps_sdio_clk),
    .sys_hps_io_SDMMC_CMD  (hps_sdio_cmd),
    .sys_hps_io_SDMMC_D0   (hps_sdio_d[0]),
    .sys_hps_io_SDMMC_D1   (hps_sdio_d[1]),
    .sys_hps_io_SDMMC_D2   (hps_sdio_d[2]),
    .sys_hps_io_SDMMC_D3   (hps_sdio_d[3]),

    .sys_hps_io_USB0_CLK   (hps_usb_clk),
    .sys_hps_io_USB0_STP   (hps_usb_stp),
    .sys_hps_io_USB0_DIR   (hps_usb_dir),
    .sys_hps_io_USB0_NXT   (hps_usb_nxt),
    .sys_hps_io_USB0_DATA0 (hps_usb_d[0]),
    .sys_hps_io_USB0_DATA1 (hps_usb_d[1]),
    .sys_hps_io_USB0_DATA2 (hps_usb_d[2]),
    .sys_hps_io_USB0_DATA3 (hps_usb_d[3]),
    .sys_hps_io_USB0_DATA4 (hps_usb_d[4]),
    .sys_hps_io_USB0_DATA5 (hps_usb_d[5]),
    .sys_hps_io_USB0_DATA6 (hps_usb_d[6]),
    .sys_hps_io_USB0_DATA7 (hps_usb_d[7]),

    .sys_hps_io_UART0_RX (hps_uart_rx),
    .sys_hps_io_UART0_TX (hps_uart_tx),

    .sys_hps_io_I2C1_SDA (hps_i2c_sda),
    .sys_hps_io_I2C1_SCL (hps_i2c_scl),

    .sys_hps_io_jtag_tck (hps_jtag_tck),
    .sys_hps_io_jtag_tms (hps_jtag_tms),
    .sys_hps_io_jtag_tdo (hps_jtag_tdo),
    .sys_hps_io_jtag_tdi (hps_jtag_tdi),
    //Terminate the CS_JTAG.
    .sys_hps_h2f_cs_ntrst (1'b1),
    .sys_hps_h2f_cs_tck   (1'b1),
    .sys_hps_h2f_cs_tdi   (1'b1),
    .sys_hps_h2f_cs_tdo   (),
    .sys_hps_h2f_cs_tdoen (),
    .sys_hps_h2f_cs_tms   (1'b1),

    .sys_hps_io_gpio1_io0  (hps_gpio_eth_irq),
    .sys_hps_io_gpio1_io1  (hps_gpio_usb_oci),
    .sys_hps_io_gpio1_io4  (hps_gpio_btn[0]),
    .sys_hps_io_gpio1_io5  (hps_gpio_btn[1]),
    .sys_hps_io_gpio1_io19 (hps_gpio_led[1]),
    .sys_hps_io_gpio1_io20 (hps_gpio_led[0]),
    .sys_hps_io_gpio1_io21 (hps_gpio_led[2]),

    .h2f_reset_reset (h2f_reset),

    .sys_hps_f2h_stm_hwevents (stm_hw_events),

    .sys_spi_MISO (1'b0),
    .sys_spi_MOSI (),
    .sys_spi_SCLK (),
    .sys_spi_SS_n (),

    .corundum_refclk_in_refclk_fgt_4                    (qsfp_refclk_p),
    .corundum_eth_serial_o_tx_serial                    (qsfp_tx_p),
    .corundum_eth_serial_o_tx_serial_n                  (qsfp_tx_n),
    .corundum_eth_serial_i_rx_serial                    (qsfp_rx_p),
    .corundum_eth_serial_i_rx_serial_n                  (qsfp_rx_n),

    .corundum_eth_i_clk_pll_clk                         (eth_clk_pll_in),
    .corundum_eth_o_clk_pll_clk                         (eth_clk_pll_out),
    .corundum_eth_o_sys_pll_locked_o_sys_pll_locked     (mac_sys_pll_locked),
    .corundum_eth_i_rst_n_reset_n                       (mac_rst_n),
    .corundum_eth_i_tx_rst_n_reset_n                    (1'b1),
    .corundum_eth_i_rx_rst_n_reset_n                    (1'b1),
    .corundum_eth_reset_status_ports_o_rst_ack_n        (mac_rst_ack_n),
    .corundum_eth_reset_status_ports_o_tx_rst_ack_n     (),
    .corundum_eth_reset_status_ports_o_rx_rst_ack_n     (),
    .corundum_eth_clock_status_ports_o_cdr_lock         (),
    .corundum_eth_clock_status_ports_o_tx_pll_locked    (mac_tx_pll_locked),
    .corundum_eth_clock_status_ports_o_tx_lanes_stable  (mac_tx_lanes_stable),
    .corundum_eth_clock_status_ports_o_rx_pcs_ready     (mac_rx_pcs_ready),
    .corundum_eth_clk_rec_div64_clk                     (),
    .corundum_eth_status_ports_o_rx_block_lock          (),
    .corundum_eth_status_ports_o_rx_am_lock             (),
    .corundum_eth_status_ports_o_local_fault_status     (),
    .corundum_eth_status_ports_o_remote_fault_status    (),
    .corundum_eth_status_ports_i_stats_snapshot         (1'b0),
    .corundum_eth_status_ports_o_rx_hi_ber              (),
    .corundum_eth_status_ports_o_rx_pcs_fully_aligned   (),

    .corundum_eth_tx_streaming_data                     (mac_tx_data),
    .corundum_eth_tx_streaming_valid                    (mac_tx_valid),
    .corundum_eth_tx_streaming_ready                    (mac_tx_ready),
    .corundum_eth_tx_streaming_startofpacket            (mac_tx_startofpacket),
    .corundum_eth_tx_streaming_endofpacket              (mac_tx_endofpacket),
    .corundum_eth_tx_streaming_empty                    (mac_tx_empty),
    .corundum_eth_tx_streaming_error                    (mac_tx_error),
    .corundum_eth_tx_ports_i_tx_skip_crc                (1'b0),
    .corundum_eth_rx_streaming_data                     (mac_rx_data),
    .corundum_eth_rx_streaming_valid                    (mac_rx_valid),
    .corundum_eth_rx_streaming_startofpacket            (mac_rx_startofpacket),
    .corundum_eth_rx_streaming_endofpacket              (mac_rx_endofpacket),
    .corundum_eth_rx_streaming_empty                    (mac_rx_empty),
    .corundum_eth_rx_streaming_error                    (mac_rx_error),
    .corundum_eth_rx_ports_o_rxstatus_data              (),
    .corundum_eth_rx_ports_o_rxstatus_valid             (),
    .corundum_eth_pfc_ports_i_tx_pfc                    (8'd0),
    .corundum_eth_pfc_ports_o_rx_pfc                    (),
    .corundum_eth_sfc_ports_i_tx_pause                  (1'b0),
    .corundum_eth_sfc_ports_o_rx_pause                  (),

`ifndef ETH_NO_PTP
    .corundum_eth_ptp_ports_tx_tod_data                 (mac_ptp_tx_tod),
    .corundum_eth_ptp_ports_tx_tod_valid                (mac_ptp_tx_tod_valid),
    .corundum_eth_ptp_ports_rx_tod_data                 (mac_ptp_rx_tod),
    .corundum_eth_ptp_ports_rx_tod_valid                (mac_ptp_rx_tod_valid),
    .corundum_eth_ptp_ports_i_ptp_ts_req                (mac_ptp_ts_req),
    .corundum_eth_ptp_ports_i_ptp_fp                    (mac_ptp_fp),
    .corundum_eth_ptp_ports_o_ptp_ets_valid             (mac_ptp_ets_valid),
    .corundum_eth_ptp_ports_o_ptp_ets                   (mac_ptp_ets),
    .corundum_eth_ptp_ports_o_ptp_ets_fp                (mac_ptp_ets_fp),
    .corundum_eth_ptp_ports_o_ptp_rx_its                (mac_ptp_rx_its),
    .corundum_eth_ptp_ports_i_ptp_ins_ets               (1'b0),
    .corundum_eth_ptp_ports_i_ptp_ins_cf                (1'b0),
    .corundum_eth_ptp_ports_i_ptp_zero_csum             (1'b0),
    .corundum_eth_ptp_ports_i_ptp_update_eb             (1'b0),
    .corundum_eth_ptp_ports_i_ptp_p2p                   (1'b0),
    .corundum_eth_ptp_ports_i_ptp_asym                  (1'b0),
    .corundum_eth_ptp_ports_i_ptp_asym_sign             (1'b0),
    .corundum_eth_ptp_ports_i_ptp_asym_p2p_idx          (7'd0),
    .corundum_eth_ptp_ports_i_ptp_ts_offset             (16'd0),
    .corundum_eth_ptp_ports_i_ptp_cf_offset             (16'd0),
    .corundum_eth_ptp_ports_i_ptp_csum_offset           (16'd0),
    .corundum_eth_ptp_ports_i_ptp_tx_its                (96'd0),
    .corundum_eth_ptp_ports_o_tx_ptp_offset_data_valid  (),
    .corundum_eth_ptp_ports_o_rx_ptp_offset_data_valid  (),
    .corundum_eth_ptp_ports_o_tx_ptp_ready              (),
    .corundum_eth_ptp_ports_o_rx_ptp_ready              (),
    .corundum_eth_ptp_ports_ptp_link                    (ptp_link),
`endif

    .corundum_mac_sys_pll_locked                        (mac_sys_pll_locked),
    .corundum_mac_rst_n                                 (mac_rst_n),
    .corundum_mac_rst_ack_n                             (mac_rst_ack_n),
    .corundum_mac_tx_lanes_stable                       (mac_tx_lanes_stable),
    .corundum_mac_rx_pcs_ready                          (mac_rx_pcs_ready),
    .corundum_mac_tx_data                               (mac_tx_data),
    .corundum_mac_tx_valid                              (mac_tx_valid),
    .corundum_mac_tx_ready                              (mac_tx_ready),
    .corundum_mac_tx_startofpacket                      (mac_tx_startofpacket),
    .corundum_mac_tx_endofpacket                        (mac_tx_endofpacket),
    .corundum_mac_tx_empty                              (mac_tx_empty),
    .corundum_mac_tx_error                              (mac_tx_error),
    .corundum_mac_rx_data                               (mac_rx_data),
    .corundum_mac_rx_valid                              (mac_rx_valid),
    .corundum_mac_rx_startofpacket                      (mac_rx_startofpacket),
    .corundum_mac_rx_endofpacket                        (mac_rx_endofpacket),
    .corundum_mac_rx_empty                              (mac_rx_empty),
    .corundum_mac_rx_error                              (mac_rx_error),
`ifndef ETH_NO_PTP
    .corundum_mac_ptp_tx_tod                            (mac_ptp_tx_tod),
    .corundum_mac_ptp_tx_tod_valid                      (mac_ptp_tx_tod_valid),
    .corundum_mac_ptp_rx_tod                            (mac_ptp_rx_tod),
    .corundum_mac_ptp_rx_tod_valid                      (mac_ptp_rx_tod_valid),
    .corundum_mac_ptp_ts_req                            (mac_ptp_ts_req),
    .corundum_mac_ptp_fp                                (mac_ptp_fp),
    .corundum_mac_ptp_ets_valid                         (mac_ptp_ets_valid),
    .corundum_mac_ptp_ets                               (mac_ptp_ets),
    .corundum_mac_ptp_ets_fp                            (mac_ptp_ets_fp),
    .corundum_mac_ptp_rx_its                            (mac_ptp_rx_its),
`endif

    .corundum_qsfp_qsfp_modsell                         (qsfp_modsell),
    .corundum_qsfp_qsfp_resetl                          (qsfp_resetl),
    .corundum_qsfp_qsfp_lpmode                          (qsfp_lpmode),
    .corundum_qsfp_qsfp_modprsl                         (qsfp_modprsl),
    .corundum_qsfp_qsfp_intl                            (qsfp_intl),
    .corundum_qsfp_scl_i                                (qsfp_scl),
    .corundum_qsfp_scl_o                                (qsfp_scl_o),
    .corundum_qsfp_scl_t                                (qsfp_scl_t),
    .corundum_qsfp_sda_i                                (qsfp_sda),
    .corundum_qsfp_sda_o                                (qsfp_sda_o),
    .corundum_qsfp_sda_t                                (qsfp_sda_t));

endmodule
