###############################################################################
## Copyright (C) 2026 Analog Devices, Inc. All rights reserved.
## Short identifier: ADIBSD
##
## Redistribution and use in source and binary forms, with or without modification,
## are permitted provided that the following conditions are met:
##     - Redistributions of source code must retain the above copyright
##       notice, this list of conditions and the following disclaimer.
##     - Redistributions in binary form must reproduce the above copyright
##       notice, this list of conditions and the following disclaimer in
##       the documentation and/or other materials provided with the
##       distribution.
##     - Neither the name of Analog Devices, Inc. nor the names of its
##       contributors may be used to endorse or promote products derived
##       from this software without specific prior written permission.
##     - The use of this software may or may not infringe the patent rights
##       of one or more patent holders. This license does not release you
##       from the requirement that you obtain separate licenses from these
##       patent holders to use this software.
##     - Use of the software either in source or binary form, must be run
##       on or directly connected to an Analog Devices Inc. component.
##
## THIS SOFTWARE IS PROVIDED BY ANALOG DEVICES "AS IS" AND ANY EXPRESS OR IMPLIED WARRANTIES,
## INCLUDING, BUT NOT LIMITED TO, NON-INFRINGEMENT, MERCHANTABILITY AND FITNESS FOR A
## PARTICULAR PURPOSE ARE DISCLAIMED.
##
## IN NO EVENT SHALL ANALOG DEVICES BE LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL,
## EXEMPLARY, OR CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT LIMITED TO, INTELLECTUAL PROPERTY
## RIGHTS, PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES; LOSS OF USE, DATA, OR PROFITS; OR
## BUSINESS INTERRUPTION) HOWEVER CAUSED AND ON ANY THEORY OF LIABILITY, WHETHER IN CONTRACT,
## STRICT LIABILITY, OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF
## THE USE OF THIS SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
###############################################################################

# One Corundum 10GE-1 port on the GTS Ethernet Hard IP, with 2-step PTP unless
# eth_ptp is 0, for the a5e carrier. TX runs on o_clk_tx_div and RX on
# o_clk_rec_div (156.25 MHz), for the MAC, the ToD and Corundum alike, as
# ad_corundum_fm87 does at 10G.
proc ad_corundum_a5e {{eth_ptp 1}} {
  add_instance corundum_systemclk intel_systemclk_gts
  set_instance_parameter_value corundum_systemclk syspll_mod_0 {ETHERNET_FREQ_322_156}
  set_instance_parameter_value corundum_systemclk refclk_xcvr_freq_mhz_0 {156.250000}

  # the carrier's gts_reset serves the HPS USB 3.1 PHY only (SRC_RS_DISABLE)
  add_instance corundum_gts_reset intel_srcss_gts
  set_instance_parameter_value corundum_gts_reset NUM_BANKS_SHORELINE 1
  set_instance_parameter_value corundum_gts_reset NUM_LANES_SHORELINE 1

  add_instance corundum_eth intel_eth_gts
  foreach {p v} {
    ETH_MODE_GUI 10G-1  CLIENT_INT_GUI 1  PHY_REFCLK_GUI 156.250000  SYSPLL_RATE_GUI 1
    ENABLE_ASYNC_ADAPTERS_GUI 1  READY_LATENCY_GUI 0
    p0_tx_max_frame_size_gui 9214  p0_rx_max_frame_size_gui 9214
  } { set_instance_parameter_value corundum_eth $p $v }
  set_instance_parameter_value corundum_eth ENABLE_PTP_GUI $eth_ptp
  if {$eth_ptp} {
    set_instance_parameter_value corundum_eth PTP_FP_WIDTH_GUI 8
  }
  # the MAC passes the FCS to the client by default; Corundum expects it removed
  set_instance_parameter_value corundum_eth p0_rx_bytes_to_remove_gui {REMOVE CRC BYTES}

  add_instance corundum_ptp_sample_pll altera_iopll
  foreach {p v} {
    gui_reference_clock_frequency 100.0  gui_number_of_clocks 1
    gui_output_clock_frequency0 114.285714  gui_pll_auto_reset 1
  } { set_instance_parameter_value corundum_ptp_sample_pll $p $v }
  add_connection sys_clk.clk corundum_ptp_sample_pll.refclk
  add_connection sys_clk.clk_reset corundum_ptp_sample_pll.reset

  add_connection corundum_systemclk.o_syspll_c0 corundum_eth.i_clk_sys
  add_connection corundum_gts_reset.o_pma_cu_clk corundum_eth.i_pma_cu_clk
  add_connection corundum_eth.src_rs_req corundum_gts_reset.i_src_rs_req
  add_connection corundum_gts_reset.o_src_rs_grant corundum_eth.src_rs_grant
  add_connection corundum_eth.o_clk_pll corundum_eth.i_clk_pll
  add_connection corundum_eth.clk_tx_div corundum_eth.i_tx_clk
  add_connection corundum_eth.clk_rec_div corundum_eth.i_rx_clk
  if {$eth_ptp} {
    add_connection corundum_eth.clk_tx_div corundum_eth.ptp_clk_tx_tod
    add_connection corundum_eth.clk_rec_div corundum_eth.ptp_clk_rx_tod
    add_connection corundum_ptp_sample_pll.outclk0 corundum_eth.ptp_clk_sample
  }
  add_connection sys_clk.clk corundum_eth.i_reconfig_clk
  add_connection sys_clk.clk_reset corundum_eth.i_reconfig_reset

  add_instance corundum corundum_core
  set_instance_parameter_value corundum BOARD a5e
  set_instance_parameter_value corundum ETH_PTP $eth_ptp
  set_instance_parameter_value corundum BUILD_DATE [clock seconds]
  add_connection sys_dma_clk.clk corundum.clk
  add_connection sys_dma_clk.clk_reset corundum.rst
  add_connection corundum_ptp_sample_pll.outclk0 corundum.ptp_sample_clk

  add_instance corundum_ethernet ethernet_a5e
  set_instance_parameter_value corundum_ethernet ETH_PTP $eth_ptp
  add_connection sys_dma_clk.clk corundum_ethernet.clk
  add_connection sys_dma_clk.clk_reset corundum_ethernet.rst
  add_connection corundum_eth.clk_tx_div corundum_ethernet.mac_tx_clk
  add_connection corundum_eth.clk_rec_div corundum_ethernet.mac_rx_clk
  foreach intf {eth_tx eth_rx ctrl_reg} {
    add_connection corundum.$intf corundum_ethernet.$intf
  }

  ad_cpu_interconnect 0x01000000 corundum.s_axil
  ad_cpu_interconnect 0x02000000 corundum_eth.reconfig_eth_slave
  ad_dma_interconnect corundum.m_axi 0x00000000 128
  ad_cpu_interrupt 8 corundum.irq

  set internal {i_clk_sys i_pma_cu_clk src_rs_req src_rs_grant o_clk_pll i_clk_pll
                i_tx_clk i_rx_clk clk_tx_div clk_rec_div
                i_reconfig_clk i_reconfig_reset reconfig_eth_slave}
  if {$eth_ptp} { lappend internal ptp_clk_tx_tod ptp_clk_rx_tod ptp_clk_sample }
  foreach intf [get_instance_interfaces corundum_eth] {
    if {[lsearch $internal $intf] == -1} {
      add_interface corundum_eth_$intf conduit end
      set_interface_property corundum_eth_$intf EXPORT_OF corundum_eth.$intf
    }
  }
  foreach intf [get_instance_interfaces corundum_systemclk] {
    if {$intf != "o_syspll_c0"} {
      add_interface corundum_systemclk_$intf conduit end
      set_interface_property corundum_systemclk_$intf EXPORT_OF corundum_systemclk.$intf
    }
  }
  foreach intf [get_instance_interfaces corundum_gts_reset] {
    if {[lsearch {o_pma_cu_clk i_src_rs_req o_src_rs_grant} $intf] == -1} {
      add_interface corundum_gts_reset_$intf conduit end
      set_interface_property corundum_gts_reset_$intf EXPORT_OF corundum_gts_reset.$intf
    }
  }
  foreach intf {mac sfp} {
    add_interface corundum_$intf conduit end
    set_interface_property corundum_$intf EXPORT_OF corundum_ethernet.$intf
  }
}
