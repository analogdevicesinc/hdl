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

# ETH_PTP: 1 for 2-step PTP
set eth_ptp [get_env_param ETH_PTP 1]
adi_project ethernet_a5e [list \
  ETH_PTP $eth_ptp \
]

# without PTP, the GTS IP has no PTP interfaces; system_top.v leaves them out
if {!$eth_ptp} {
  set_global_assignment -name VERILOG_MACRO "ETH_NO_PTP=1"
}

source $ad_hdl_dir/projects/common/a5e/a5e_system_assign.tcl

# SFP2 (J15) on GTS bank 4A CH3, the only SFP channel with the Ethernet MAC
set_location_assignment PIN_BC29 -to sfp_refclk_p
set_location_assignment PIN_BJ1 -to sfp_rx_p
set_location_assignment PIN_BJ3 -to sfp_rx_n
set_location_assignment PIN_BG7 -to sfp_tx_p
set_location_assignment PIN_BG10 -to sfp_tx_n
set_instance_assignment -name IO_STANDARD "CURRENT MODE LOGIC (CML)" -to sfp_refclk_p
set_instance_assignment -name IO_STANDARD "HIGH SPEED DIFFERENTIAL I/O" -to sfp_rx_p
set_instance_assignment -name IO_STANDARD "HIGH SPEED DIFFERENTIAL I/O" -to sfp_tx_p

set_location_assignment PIN_BK22 -to sfp_mod_abs
set_location_assignment PIN_BH19 -to sfp_tx_fault
set_location_assignment PIN_BF16 -to sfp_rx_los
set_location_assignment PIN_BF36 -to sfp_rs0
set_location_assignment PIN_BF29 -to sfp_rs1
set_location_assignment PIN_BF25 -to sfp_tx_disable
# SFP2 I2C is the FPGA_GP_3V3 bus, shared with the clock devices and MAX10
set_location_assignment PIN_BU118 -to sfp_scl
set_location_assignment PIN_BR118 -to sfp_sda
foreach p {sfp_mod_abs sfp_tx_fault sfp_rx_los sfp_rs0 sfp_rs1 sfp_tx_disable sfp_scl sfp_sda} {
  set_instance_assignment -name IO_STANDARD "3.3-V LVCMOS" -to $p
}

# CLK_SEL of the Si53307 refclk mux (U419) through an NMOS: low selects the
# Si5332 SFP clock, high the Si5518 QSFP1 clock. The pin has no pull.
set_location_assignment PIN_B39 -to sfp_refclk_sel
set_instance_assignment -name IO_STANDARD "1.8-V LVCMOS" -to sfp_refclk_sel

set_global_assignment -name PRESERVE_UNUSED_XCVR_CHANNEL ON
set_global_assignment -name OPTIMIZATION_MODE "Superior Performance"

execute_flow -compile
