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

# sys_clk is already clocked by the corundum_ptp_sample_pll IOPLL SDC
# (i_system_bd|corundum_ptp_sample_pll|corundum_ptp_sample_pll_refclk).
create_clock -period  "6.000 ns"  -name emif_ref_clk        [get_ports {emif_hps_pll_ref_clk}]
create_clock -period  "6.400 ns"  -name qsfp_refclk         [get_ports {qsfp_refclk_p}]

derive_clock_uncertainty

source ../../common/fm87/jtag.sdc

set_false_path -from [get_registers *altera_reset_synchronizer:alt_rst_sync_uq1|altera_reset_synchronizer_int_chain_out*]

# The eth_f channel index and the adapter tile/channel name
# (ethernet_fm87_auto_tiles|<tile>||tx_clkout|ch<n>) come from placement, so
# they are matched by wildcard; a match count other than one is a critical
# warning instead of a silently empty clock group.
proc fm87_one_clock {pattern} {
  set clk [get_clocks -nowarn $pattern]
  set n [get_collection_size $clk]
  if {$n != 1} {
    post_message -type critical_warning "system_constr.sdc: clock filter $pattern matched $n clocks, expected 1"
  }
  return $clk
}

# The PTP tile adapter exists only with PTP (not at 40G).
set fm87_ptp_adpt [expr {[get_collection_size [get_registers -nowarn {*i_ptp_adpt_rst_sync|cdc_sync_stage1*}]] > 0}]

# Corundum's CDC carries its own constraints
set fm87_clk_groups [list \
  -group [fm87_one_clock {i_system_bd|corundum_eth|corundum_eth|tx_clkout2|ch*}] \
  -group [fm87_one_clock {i_system_bd|corundum_eth|corundum_eth|rx_clkout2|ch*}] \
]
if {$fm87_ptp_adpt} {
  lappend fm87_clk_groups -group [fm87_one_clock {ethernet_fm87_auto_tiles|*||tx_clkout|ch*}]
}
lappend fm87_clk_groups \
  -group [get_clocks {hps_user0_clk}] \
  -group [get_clocks {i_system_bd|corundum_ptp_sample_pll|corundum_ptp_sample_pll_refclk}] \
  -group [get_clocks {i_system_bd|corundum_ptp_sample_pll|corundum_ptp_sample_pll_outclk0}]
set_clock_groups -asynchronous {*}$fm87_clk_groups

if {$fm87_ptp_adpt} {
  set_false_path -to [get_registers {*i_ptp_adpt_rst_sync|cdc_sync_stage1*}]
}
