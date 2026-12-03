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

# sys_clk and emif_hps_ref_clk get their clocks from the IOPLL and EMIF
# constraints
create_clock -period  "6.400 ns"  -name sfp_refclk          [get_ports {sfp_refclk_p}]

derive_clock_uncertainty

set_false_path \
    -from [get_registers *altera_reset_synchronizer:alt_rst_sync_uq1|altera_reset_synchronizer_int_chain_out*]

# Corundum's CDC carries its own constraints
set_clock_groups -asynchronous \
    -group [get_clocks {i_system_bd|corundum_eth|corundum_eth|sip_inst|tx_clkout2}] \
    -group [get_clocks {i_system_bd|corundum_eth|corundum_eth|sip_inst|rx_clkout2}] \
    -group [get_clocks {h2f_user0_clk_src}] \
    -group [get_clocks {i_system_bd|sys_dma_pll|sys_dma_pll_outclk0}] \
    -group [get_clocks {hps_internal_osc}] \
    -group [get_clocks {i_system_bd|corundum_ptp_sample_pll|corundum_ptp_sample_pll_refclk \
                        i_system_bd|sys_dma_pll|sys_dma_pll_refclk}] \
    -group [get_clocks {i_system_bd|corundum_ptp_sample_pll|corundum_ptp_sample_pll_outclk0}]

# system_top.v loops the F2SDRAM warm-reset request back as its acknowledge;
# the handshake is asynchronous
set_false_path -through [get_pins -compatibility_mode {*sundancemesa_hps_inst|s2f_pending_rst_req*}] \
               -through [get_pins -compatibility_mode {*sundancemesa_hps_inst|f2s_pending_rst_ack*}]

create_clock -name {altera_reserved_tck} -period 62.5 [get_ports {altera_reserved_tck}]
set_clock_groups -asynchronous -group [get_clocks {altera_reserved_tck}]
set_false_path -from [get_ports {altera_reserved_tdi altera_reserved_tms}]
set_false_path -to [get_ports {altera_reserved_tdo}]

set_false_path -from [get_ports {sys_resetn fpga_btn[*] fpga_dipsw[*] sfp_scl sfp_sda}]
set_false_path -to [get_ports {fpga_led[*] sfp_scl sfp_sda sfp_tx_disable}]
