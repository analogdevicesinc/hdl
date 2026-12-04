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

# The interface between the corundum_core Platform Designer component and the
# ethernet_<board> MAC glue, sourced by both _hw.tcl files so the two sides
# cannot diverge.

# MAC width and PTP per ETH_RATE; the F-tile MAC has no IEEE 1588 at 40GE-4
# (UG 683023 Table 2), and there is none with ETH_PTP 0
proc corundum_intel_eth_derive {} {
  switch -- [get_parameter_value ETH_RATE] {
    40      { lassign {128 4 0} w e ptp }
    100     { lassign {512 6 1} w e ptp }
    default { lassign {64 3 1} w e ptp }
  }
  set ptp [expr {$ptp && [get_parameter_value ETH_PTP]}]
  set_parameter_value MAC_DATA_WIDTH $w
  if {"MAC_EMPTY_WIDTH" in [get_parameters]} { set_parameter_value MAC_EMPTY_WIDTH $e }
  set_parameter_value MAC_KEEP_WIDTH [expr {$w / 8}]
  set_parameter_value PTP_TS_ENABLE $ptp
  set_parameter_value RX_USER_WIDTH [expr {$ptp ? 97 : 1}]
}

proc corundum_intel_eth_params {} {
  ad_ip_parameter ETH_RATE INTEGER 10 false {
    ALLOWED_RANGES {10 25 40 100}
    AFFECTS_GENERATION true
  }
  ad_ip_parameter ETH_PTP INTEGER 1 false { ALLOWED_RANGES {0 1} }
  ad_ip_parameter MAC_DATA_WIDTH INTEGER 64 true { DERIVED true }
  ad_ip_parameter MAC_KEEP_WIDTH INTEGER 8 false { DERIVED true }
  ad_ip_parameter PTP_TS_ENABLE INTEGER 1 true { DERIVED true }
  ad_ip_parameter RX_USER_WIDTH INTEGER 97 false { DERIVED true }
}

# side: eth for ethernet_<board> (directions as listed), core for corundum_core
proc corundum_intel_eth_intf {side} {
  set flip [string equal $side core]
  foreach {intf ports} {
    eth_tx {
      eth_tx_clk Output 1  eth_tx_rst Output 1  eth_tx_ptp_clk Output 1  eth_tx_ptp_rst Output 1
      eth_tx_ptp_ts Input 96  eth_tx_ptp_ts_step Input 1  eth_tx_status Output 1
      axis_eth_tx_tdata Input MAC_DATA_WIDTH  axis_eth_tx_tkeep Input MAC_KEEP_WIDTH
      axis_eth_tx_tvalid Input 1  axis_eth_tx_tready Output 1  axis_eth_tx_tlast Input 1
      axis_eth_tx_tuser Input 7
      axis_eth_tx_ptp_ts Output 96  axis_eth_tx_ptp_ts_tag Output 6
      axis_eth_tx_ptp_ts_valid Output 1  axis_eth_tx_ptp_ts_ready Input 1
    }
    eth_rx {
      eth_rx_clk Output 1  eth_rx_rst Output 1  eth_rx_ptp_clk Output 1  eth_rx_ptp_rst Output 1
      eth_rx_ptp_ts Input 96  eth_rx_ptp_ts_step Input 1  eth_rx_status Output 1
      axis_eth_rx_tdata Output MAC_DATA_WIDTH  axis_eth_rx_tkeep Output MAC_KEEP_WIDTH
      axis_eth_rx_tvalid Output 1  axis_eth_rx_tlast Output 1  axis_eth_rx_tuser Output RX_USER_WIDTH
    }
    ctrl_reg {
      ctrl_reg_wr_addr Input 19  ctrl_reg_wr_data Input 32  ctrl_reg_wr_strb Input 4
      ctrl_reg_wr_en Input 1  ctrl_reg_wr_wait Output 1  ctrl_reg_wr_ack Output 1
      ctrl_reg_rd_addr Input 19  ctrl_reg_rd_en Input 1  ctrl_reg_rd_data Output 32
      ctrl_reg_rd_wait Output 1  ctrl_reg_rd_ack Output 1
    }
  } {
    add_interface $intf conduit [expr {$flip ? "start" : "end"}]
    foreach {port dir width} $ports {
      if {$flip} { set dir [expr {[string equal $dir Input] ? "Output" : "Input"}] }
      add_interface_port $intf $port $port $dir $width
    }
  }
}
