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

source ../../../scripts/adi_env.tcl
source ../../scripts/adi_project_intel.tcl
source $ad_hdl_dir/library/corundum/scripts/corundum_fm87_ptp_adj.tcl
source $ad_hdl_dir/library/corundum/scripts/corundum_fm87_qsys.tcl

# ETH_RATE: 10, 25, 40 or 100 (Gb/s); ETH_FEC: 0 or 528 (RS-FEC, 25G/100G only);
# ETH_PTP: 1 for 2-step PTP, which eth_f does not have at 40G
set eth_rate [get_env_param ETH_RATE 10]
set eth_fec [get_env_param ETH_FEC [expr {$eth_rate in {10 40} ? 0 : 528}]]
foreach {- - lanes mode_ptp} [corundum_fm87_eth_mode $eth_rate $eth_fec] break
set eth_ptp [get_env_param ETH_PTP $mode_ptp]
if {$eth_ptp && !$mode_ptp} {
  error "eth_f has no PTP at ${eth_rate}G"
}
adi_project ethernet_fm87 [list \
  ETH_RATE $eth_rate \
  ETH_FEC $eth_fec \
  ETH_PTP $eth_ptp \
]

# without PTP, eth_f has no PTP interfaces; system_top.v leaves them out
if {!$eth_ptp} {
  set_global_assignment -name VERILOG_MACRO "ETH_NO_PTP=1"
}

source $ad_hdl_dir/projects/common/fm87/fm87_system_assign.tcl
set_global_assignment -name VERILOG_FILE $ad_hdl_dir/projects/common/fm87/gpio_slave.v
set_global_assignment -name VERILOG_FILE $ad_hdl_dir/library/util_cdc/sync_bits.v

# QSFP-DD refclk and lanes (README pin tables). At 40G and 100G eth_f lane 0 is
# QSFP-DD lane 3, as in the Intel eth_f example design for this board.
set_instance_assignment -name IO_STANDARD "CURRENT MODE LOGIC (CML)" -to qsfp_refclk_p
set_location_assignment PIN_R14 -to qsfp_refclk_p

if {$eth_rate in {40 100}} {
  set qsfp_pins {
    AC10 AB11 AC4 AB5
    Y7   AA8  T1  U2
    W10  V11  W4  V5
    T7   U8   M1  N2
  }
} else {
  set qsfp_pins {T7 U8 M1 N2}
}
set i 0
foreach {tx_p tx_n rx_p rx_n} $qsfp_pins {
  foreach {port pin} [list qsfp_tx_p $tx_p qsfp_tx_n $tx_n qsfp_rx_p $rx_p qsfp_rx_n $rx_n] {
    set_location_assignment PIN_$pin -to $port\[$i\]
    set_instance_assignment -name IO_STANDARD "HIGH SPEED DIFFERENTIAL I/O" -to $port\[$i\]
  }
  incr i
}

# BTI mitigation for the unused F-tile channels (Intel eth_f example design)
set_global_assignment -name PRESERVE_UNUSED_XCVR_CHANNEL ON

# QSFP-DD sideband; banks 2D/2E run at 1.2 V, MAX3378 translators (U39/U40)
# shift to the module's 3.3 V.
set_location_assignment PIN_CL24 -to qsfp_modsell
set_location_assignment PIN_CM23 -to qsfp_resetl
set_location_assignment PIN_CR24 -to qsfp_modprsl
set_location_assignment PIN_CP23 -to qsfp_lpmode
set_location_assignment PIN_CL26 -to qsfp_intl
set_location_assignment PIN_DE52 -to qsfp_scl
set_location_assignment PIN_DD51 -to qsfp_sda

foreach p {qsfp_modsell qsfp_resetl qsfp_modprsl qsfp_lpmode qsfp_intl qsfp_scl qsfp_sda} {
  set_instance_assignment -name IO_STANDARD "1.2 V" -to $p
}

set_global_assignment -name OPTIMIZATION_MODE "Superior Performance"

# the routing adjust ROM exists in every build, so its MIF is always written
set ptp_lanes [expr {$eth_ptp ? $lanes : 0}]
corundum_fm87_ptp_adj_init

execute_flow -compile

if {$ptp_lanes} {
  corundum_fm87_ptp_adj_update ethernet_fm87 $ptp_lanes
}
