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

# returns {ETH_MODE_GUI RSFEC_TYPE_GUI lanes ptp}; RS528 is RSFEC_TYPE_GUI 2.
# eth_f has no PTP and no RS-FEC at 40GE-4 (UG 683023 Table 2).
proc corundum_fm87_eth_mode {rate fec} {
  switch -- $rate/$fec {
    10/0    { return {10G-1 0 1 1} }
    25/0    { return {25G-1 0 1 1} }
    25/528  { return {25G-1 2 1 1} }
    40/0    { return {40G-4 0 4 0} }
    100/0   { return {100G-4 0 4 1} }
    100/528 { return {100G-4 2 4 1} }
    default { error "unsupported ETH_RATE/ETH_FEC: $rate/$fec" }
  }
}

proc ad_corundum_fm87 {refclk_idx eth_rate eth_fec {eth_ptp 1}} {
  global ad_hdl_dir

  foreach {eth_mode rsfec_type lanes ptp} [corundum_fm87_eth_mode $eth_rate $eth_fec] break
  set ptp [expr {$ptp && $eth_ptp}]

  add_instance corundum_systemclk systemclk_f
  set_instance_parameter_value corundum_systemclk syspll_mod_0 {ETHERNET_FREQ_805_156}
  set_instance_parameter_value corundum_systemclk syspll_refclk_src_0 "RefClk #$refclk_idx"
  set_instance_parameter_value corundum_systemclk refclk_fgt_output_enable_$refclk_idx 1
  set_instance_parameter_value corundum_systemclk refclk_fgt_freq_mhz_$refclk_idx {156.250000}
  add_interface corundum_refclk clock sink
  set_interface_property corundum_refclk EXPORT_OF corundum_systemclk.refclk_fgt

  add_instance corundum_eth eth_f
  foreach {p v} [list \
    ETH_MODE_GUI $eth_mode  RSFEC_TYPE_GUI $rsfec_type  CLIENT_INT_GUI 1 \
    PHY_REFCLK_GUI 156.250000  SYSPLL_RATE_GUI 0 \
    tx_max_frame_size_gui 9214  rx_max_frame_size_gui 9214  ready_latency_gui 0 \
    enable_async_adapters_gui 1  enable_ptp_gui $ptp  ptp_acc_mode_gui 1  ptp_fp_width_gui 8 \
  ] { set_instance_parameter_value corundum_eth $p $v }

  add_instance corundum_ptp_sample_pll altera_iopll
  source $ad_hdl_dir/library/corundum/scripts/corundum_fm87_ptp_iopll.tcl
  add_connection sys_clk.clk corundum_ptp_sample_pll.refclk
  add_connection sys_clk.clk_reset corundum_ptp_sample_pll.reset

  add_connection corundum_systemclk.out_systempll_clk_0 corundum_eth.i_clk_sys
  add_connection corundum_systemclk.out_refclk_fgt_$refclk_idx corundum_eth.i_clk_ref
  add_connection corundum_eth.clk_tx_div corundum_eth.i_tx_clk
  add_connection corundum_eth.clk_rec_div corundum_eth.i_rx_clk
  if {$ptp} {
    add_connection corundum_eth.clk_tx_div corundum_eth.ptp_clk_tx_tod
    add_connection corundum_eth.clk_rec_div corundum_eth.ptp_clk_rx_tod
    add_connection corundum_ptp_sample_pll.outclk0 corundum_eth.ptp_clk_sample
  }
  add_connection sys_clk.clk corundum_eth.i_reconfig_clk
  add_connection sys_clk.clk_reset corundum_eth.i_reconfig_reset

  add_instance corundum corundum_core
  set_instance_parameter_value corundum BOARD fm87
  set_instance_parameter_value corundum ETH_RATE $eth_rate
  set_instance_parameter_value corundum ETH_PTP $ptp
  set_instance_parameter_value corundum BUILD_DATE [clock seconds]
  add_connection sys_dma_clk.clk corundum.clk
  add_connection sys_dma_clk.clk_reset corundum.rst
  add_connection corundum_ptp_sample_pll.outclk0 corundum.ptp_sample_clk

  add_instance corundum_ethernet ethernet_fm87
  set_instance_parameter_value corundum_ethernet ETH_RATE $eth_rate
  set_instance_parameter_value corundum_ethernet ETH_PTP $ptp
  add_connection sys_dma_clk.clk corundum_ethernet.clk
  add_connection sys_dma_clk.clk_reset corundum_ethernet.rst
  add_connection corundum_eth.clk_tx_div corundum_ethernet.mac_tx_clk
  add_connection corundum_eth.clk_rec_div corundum_ethernet.mac_rx_clk
  foreach intf {eth_tx eth_rx ctrl_reg} {
    add_connection corundum.$intf corundum_ethernet.$intf
  }

  ad_cpu_interconnect 0x01000000 corundum.s_axil
  ad_cpu_interconnect 0x02000000 corundum_eth.reconfig_eth_slave
  for {set i 0} {$i < $lanes} {incr i} {
    ad_cpu_interconnect [format 0x%08x [expr {0x02400000 + $i * 0x100000}]] \
      corundum_eth.reconfig_xcvr_slave_$i
  }
  ad_dma_interconnect corundum.m_axi
  ad_cpu_interrupt 12 corundum.irq

  # i_clk_pll and ptp_ports.ptp_link go to eth_ptp_adpt_f, which is RTL-only
  # and is instantiated in system_top.v. Without PTP the IP ignores i_clk_pll
  # (UG 683023 ch. 5) and system_top.v drives it from eth_f's own o_clk_pll.
  set internal {i_clk_sys i_clk_ref i_tx_clk i_rx_clk clk_tx_div clk_rec_div
                i_reconfig_clk i_reconfig_reset reconfig_eth_slave}
  if {$ptp} { lappend internal ptp_clk_tx_tod ptp_clk_rx_tod ptp_clk_sample }
  for {set i 0} {$i < $lanes} {incr i} { lappend internal reconfig_xcvr_slave_$i }
  foreach intf [get_instance_interfaces corundum_eth] {
    if {[lsearch $internal $intf] == -1} {
      add_interface corundum_eth_$intf conduit end
      set_interface_property corundum_eth_$intf EXPORT_OF corundum_eth.$intf
    }
  }
  foreach intf {mac qsfp} {
    add_interface corundum_$intf conduit end
    set_interface_property corundum_$intf EXPORT_OF corundum_ethernet.$intf
  }
}
