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

# sfp+ cages on GTH quad 230 (GTHE4_COMMON_X1Y3)

set_property -dict {PACKAGE_PIN D2} [get_ports sfp0_rx_p]                   ; ## MGTHRXP0_230 GTHE4_CHANNEL_X1Y12
set_property -dict {PACKAGE_PIN D1} [get_ports sfp0_rx_n]                   ; ## MGTHRXN0_230
set_property -dict {PACKAGE_PIN E4} [get_ports sfp0_tx_p]                   ; ## MGTHTXP0_230
set_property -dict {PACKAGE_PIN E3} [get_ports sfp0_tx_n]                   ; ## MGTHTXN0_230
set_property -dict {PACKAGE_PIN C4} [get_ports sfp1_rx_p]                   ; ## MGTHRXP1_230 GTHE4_CHANNEL_X1Y13
set_property -dict {PACKAGE_PIN C3} [get_ports sfp1_rx_n]                   ; ## MGTHRXN1_230
set_property -dict {PACKAGE_PIN D6} [get_ports sfp1_tx_p]                   ; ## MGTHTXP1_230
set_property -dict {PACKAGE_PIN D5} [get_ports sfp1_tx_n]                   ; ## MGTHTXN1_230

# reference clock: Si570 (U56) through the SI53340 buffer (U51), 156.25 MHz

set_property -dict {PACKAGE_PIN C8} [get_ports sfp_refclk_p]                ; ## MGTREFCLK0P_230
set_property -dict {PACKAGE_PIN C7} [get_ports sfp_refclk_n]                ; ## MGTREFCLK0N_230

create_clock -name sfp_refclk -period 6.400 [get_ports sfp_refclk_p]

# sfp transmit disable (active low)

set_property -dict {PACKAGE_PIN A12 IOSTANDARD LVCMOS33 SLEW SLOW DRIVE 8} [get_ports sfp0_tx_disable_b] ; ## SFP0_TX_DISABLE
set_property -dict {PACKAGE_PIN A13 IOSTANDARD LVCMOS33 SLEW SLOW DRIVE 8} [get_ports sfp1_tx_disable_b] ; ## SFP1_TX_DISABLE

set_false_path -to [get_ports {sfp0_tx_disable_b sfp1_tx_disable_b}]
