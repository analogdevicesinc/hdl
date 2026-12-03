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
package require qsys

source ../../../../scripts/adi_env.tcl
source $ad_hdl_dir/library/scripts/adi_ip_intel.tcl
source $ad_hdl_dir/library/corundum/scripts/corundum_intel_eth_intf.tcl

ad_ip_create ethernet_a5e "Corundum GTS Ethernet MAC interface (a5e)" ethernet_a5e_elab

ad_ip_files ethernet_a5e [list \
  ethernet_a5e.v \
  ../common/corundum_intel_tx_pad.v \
  ../common/corundum_intel_tod_check.v \
  ethernet_a5e_constr.sdc \
  $ad_hdl_dir/../corundum/fpga/common/rtl/axis2avst.v \
  $ad_hdl_dir/../corundum/fpga/common/rtl/avst2axis.v \
  $ad_hdl_dir/../corundum/fpga/common/rtl/mac_ts_insert.v \
  $ad_hdl_dir/../corundum/fpga/lib/axis/rtl/sync_reset.v \
  $ad_hdl_dir/../corundum/fpga/mqnic/KR260/fpga/rtl/sync_signal.v \
  $ad_hdl_dir/../corundum/fpga/lib/axis/syn/quartus_pro/sync_reset.sdc \
]

# 10GE-1 only: the a5e's Group B part has no 25GE on the GTS MAC
# (UG 817676 Table 9)
corundum_intel_eth_params
set_parameter_property ETH_RATE ALLOWED_RANGES {10}
ad_ip_parameter MAC_EMPTY_WIDTH INTEGER 3 true { DERIVED true }

proc ethernet_a5e_elab {} {
  corundum_intel_eth_derive

  if {![get_parameter_value PTP_TS_ENABLE]} {
    foreach port {mac_ptp_tx_tod mac_ptp_tx_tod_valid mac_ptp_rx_tod mac_ptp_rx_tod_valid
                  mac_ptp_ts_req mac_ptp_fp mac_ptp_ets_valid mac_ptp_ets mac_ptp_ets_fp
                  mac_ptp_rx_its} {
      set_port_property $port TERMINATION true
    }
    foreach port {mac_ptp_ets_valid mac_ptp_ets mac_ptp_ets_fp mac_ptp_rx_its} {
      set_port_property $port TERMINATION_VALUE 0
    }
  }
}

foreach clk {clk mac_tx_clk mac_rx_clk} {
  add_interface $clk clock end
  add_interface_port $clk $clk clk Input 1
}
add_interface rst reset end
set_interface_property rst associatedClock clk
set_interface_property rst synchronousEdges DEASSERT
add_interface_port rst rst reset Input 1

corundum_intel_eth_intf eth

add_interface mac conduit end
foreach {port dir width} {
  mac_sys_pll_locked Input 1    mac_rst_n Output 1            mac_rst_ack_n Input 1
  mac_tx_lanes_stable Input 1   mac_rx_pcs_ready Input 1
  mac_tx_data Output MAC_DATA_WIDTH mac_tx_valid Output 1     mac_tx_ready Input 1
  mac_tx_startofpacket Output 1 mac_tx_endofpacket Output 1   mac_tx_empty Output MAC_EMPTY_WIDTH
  mac_tx_error Output 1         mac_rx_data Input MAC_DATA_WIDTH mac_rx_valid Input 1
  mac_rx_startofpacket Input 1  mac_rx_endofpacket Input 1    mac_rx_empty Input MAC_EMPTY_WIDTH
  mac_rx_error Input 6
  mac_ptp_tx_tod Output 96      mac_ptp_tx_tod_valid Output 1 mac_ptp_rx_tod Output 96
  mac_ptp_rx_tod_valid Output 1 mac_ptp_ts_req Output 1       mac_ptp_fp Output 8
  mac_ptp_ets_valid Input 1     mac_ptp_ets Input 96          mac_ptp_ets_fp Input 8
  mac_ptp_rx_its Input 96
} { add_interface_port mac $port [string range $port 4 end] $dir $width }

add_interface sfp conduit end
foreach {port dir width} {
  sfp_tx_disable Output 1 sfp_mod_abs Input 1 sfp_tx_fault Input 1 sfp_rx_los Input 1
  scl_i Input 1 scl_o Output 1 scl_t Output 1
  sda_i Input 1 sda_o Output 1 sda_t Output 1
} { add_interface_port sfp $port $port $dir $width }
