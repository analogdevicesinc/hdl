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

# QSFPDD3 (J355) lanes 1 to 4 on GTM quad 111 channels 0 to 3; the reference
# clock is RC21008A_GTCLK2_OUT2 (156.25 MHz) on GTM_REFCLK_111 refclk0

set_property  -dict {PACKAGE_PIN M13} [get_ports qsfp_ref_clk_p]        ; ## RC21008A_GTCLK2_OUT2_P  GTM_REFCLKP0_111
set_property  -dict {PACKAGE_PIN M12} [get_ports qsfp_ref_clk_n]        ; ## RC21008A_GTCLK2_OUT2_N  GTM_REFCLKN0_111

set_property  -dict {PACKAGE_PIN Y4}  [get_ports qsfp_rx_p[0]]          ; ## QSFPDD3_RX1_P  GTM_RXP0_111
set_property  -dict {PACKAGE_PIN Y3}  [get_ports qsfp_rx_n[0]]          ; ## QSFPDD3_RX1_N  GTM_RXN0_111
set_property  -dict {PACKAGE_PIN W2}  [get_ports qsfp_rx_p[1]]          ; ## QSFPDD3_RX2_P  GTM_RXP1_111
set_property  -dict {PACKAGE_PIN W1}  [get_ports qsfp_rx_n[1]]          ; ## QSFPDD3_RX2_N  GTM_RXN1_111
set_property  -dict {PACKAGE_PIN W6}  [get_ports qsfp_rx_p[2]]          ; ## QSFPDD3_RX3_P  GTM_RXP2_111
set_property  -dict {PACKAGE_PIN W5}  [get_ports qsfp_rx_n[2]]          ; ## QSFPDD3_RX3_N  GTM_RXN2_111
set_property  -dict {PACKAGE_PIN V4}  [get_ports qsfp_rx_p[3]]          ; ## QSFPDD3_RX4_P  GTM_RXP3_111
set_property  -dict {PACKAGE_PIN V3}  [get_ports qsfp_rx_n[3]]          ; ## QSFPDD3_RX4_N  GTM_RXN3_111

set_property  -dict {PACKAGE_PIN AD9}  [get_ports qsfp_tx_p[0]]         ; ## QSFPDD3_TX1_P  GTM_TXP0_111
set_property  -dict {PACKAGE_PIN AD8}  [get_ports qsfp_tx_n[0]]         ; ## QSFPDD3_TX1_N  GTM_TXN0_111
set_property  -dict {PACKAGE_PIN AC7}  [get_ports qsfp_tx_p[1]]         ; ## QSFPDD3_TX2_P  GTM_TXP1_111
set_property  -dict {PACKAGE_PIN AC6}  [get_ports qsfp_tx_n[1]]         ; ## QSFPDD3_TX2_N  GTM_TXN1_111
set_property  -dict {PACKAGE_PIN AC11} [get_ports qsfp_tx_p[2]]         ; ## QSFPDD3_TX3_P  GTM_TXP2_111
set_property  -dict {PACKAGE_PIN AC10} [get_ports qsfp_tx_n[2]]         ; ## QSFPDD3_TX3_N  GTM_TXN2_111
set_property  -dict {PACKAGE_PIN AB9}  [get_ports qsfp_tx_p[3]]         ; ## QSFPDD3_TX4_P  GTM_TXP3_111
set_property  -dict {PACKAGE_PIN AB8}  [get_ports qsfp_tx_n[3]]         ; ## QSFPDD3_TX4_N  GTM_TXN3_111

create_clock -name qsfp_ref_clk -period 6.400 [get_ports qsfp_ref_clk_p]

