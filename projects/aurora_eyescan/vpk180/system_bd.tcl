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

source $ad_hdl_dir/projects/common/vpk180/vpk180_system_bd.tcl
source $ad_hdl_dir/projects/scripts/adi_pd.tcl

set LANE_RATE $ad_project_params(LANE_RATE)
set QSFPDD_SIDEBAND $ad_project_params(QSFPDD_SIDEBAND)

if {[lsearch -exact {10.3125 12.5 25.78125} $LANE_RATE] < 0} {
  error "LANE_RATE $LANE_RATE is not supported (10.3125, 12.5 or 25.78125)"
}

# system ID

ad_ip_parameter axi_sysid_0 CONFIG.ROM_ADDR_BITS 9
ad_ip_parameter rom_sys_0 CONFIG.PATH_TO_FILE "$mem_init_sys_file_path/mem_init_sys.txt"
ad_ip_parameter rom_sys_0 CONFIG.ROM_ADDR_BITS 9

sysid_gen_sys_init_file "LANE_RATE=$LANE_RATE QSFPDD_SIDEBAND=$QSFPDD_SIDEBAND"

# One four lane Aurora 64B66B link on the QSFPDD3 cage: lanes 1 to 4 are
# GTM quad 111 (GTM_QUAD_X0Y9) channels 0 to 3, and the reference clock is
# the 156.25 MHz RC21008A output on GTREFCLK0 of the quad. A QSFP-DD
# loopback module closes the link.
#
# On Versal the GT is outside the Aurora core: the core connects to a
# transceiver wizard subsystem (gtwiz_versal, one gt_quad_base) through the
# per-lane GT interfaces. Those interfaces carry only the data, header,
# gearbox and polarity signals, so the PRBS controls of each channel are
# driven at pin level by axi_aurora_status. The quad registers (APB3) are
# on the CPU interconnect through the AXI4-Lite bridge of the quad
# (AXI byte offset = APB3 word address x 4, 256 KiB window).
#
# The GTM has no statistical eye scan reachable from the fabric; the bit
# error rate comes from the GTM PRBS checker counters.

# external ports

create_bd_port -dir I -type clk qsfp_ref_clk
set_property CONFIG.FREQ_HZ 156250000 [get_bd_ports qsfp_ref_clk]

create_bd_port -dir I -from 3 -to 0 qsfp_rx_p
create_bd_port -dir I -from 3 -to 0 qsfp_rx_n
create_bd_port -dir O -from 3 -to 0 qsfp_tx_p
create_bd_port -dir O -from 3 -to 0 qsfp_tx_n

# aurora core

ad_ip_instance aurora_64b66b aurora [list \
  C_GT_TYPE GTM \
  C_AURORA_LANES 4 \
  C_LINE_RATE $LANE_RATE \
  C_REFCLK_FREQUENCY 156.25 \
  interface_mode Streaming \
]

# transceiver wizard subsystem, one GTM quad with all lanes in one protocol;
# the line rate settings are taken from the aurora core GT interfaces

ad_ip_instance gtwiz_versal aurora_xcvr [list \
  GT_TYPE GTM \
  NO_OF_QUADS 1 \
  NO_OF_INTERFACE 1 \
  INTF0_NO_OF_LANES 4 \
  INTF0_GT_DIRECTION DUPLEX \
  QUAD0_PROT0_LANES 4 \
  QUAD0_PROT0_RX0_EN true \
  QUAD0_PROT0_RX1_EN true \
  QUAD0_PROT0_RX2_EN true \
  QUAD0_PROT0_RX3_EN true \
  QUAD0_PROT0_TX0_EN true \
  QUAD0_PROT0_TX1_EN true \
  QUAD0_PROT0_TX2_EN true \
  QUAD0_PROT0_TX3_EN true \
  LOCATE_BUFG CORE \
  ENABLE_REG_INTERFACE true \
  REG_CONF_INTF AXI_LITE \
  QUAD0_HSCLK0_LCPLL_LOCK_EN true \
  QUAD0_HSCLK1_LCPLL_LOCK_EN true \
  QUAD0_CH0_DEBUG_EN true \
  QUAD0_CH1_DEBUG_EN true \
  QUAD0_CH2_DEBUG_EN true \
  QUAD0_CH3_DEBUG_EN true \
]

ad_connect qsfp_ref_clk aurora_xcvr/QUAD0_GTREFCLK0
ad_connect qsfp_rx_p aurora_xcvr/QUAD0_rxp
ad_connect qsfp_rx_n aurora_xcvr/QUAD0_rxn
ad_connect qsfp_tx_p aurora_xcvr/QUAD0_txp
ad_connect qsfp_tx_n aurora_xcvr/QUAD0_txn

for {set i 0} {$i < 4} {incr i} {
  ad_connect aurora/RX_LANE$i aurora_xcvr/INTF0_RX${i}_GT_IP_Interface
  ad_connect aurora/TX_LANE$i aurora_xcvr/INTF0_TX${i}_GT_IP_Interface
}

# clocks: the register interface and the reset controller of the quad, the
# aurora init_clk and the digital monitor run on the 100 MHz system clock;
# the user clock is the TX user clock of the quad

ad_connect $sys_cpu_clk aurora_xcvr/gtwiz_freerun_clk
ad_connect $sys_cpu_resetn aurora_xcvr/QUAD0_s_axi_lite_resetn
ad_connect $sys_cpu_clk aurora/init_clk

for {set i 0} {$i < 4} {incr i} {
  ad_connect $sys_cpu_clk aurora_xcvr/QUAD0_ch${i}_dmonitorclk
}

ad_connect aurora_user_clk aurora_xcvr/INTF0_TX_usrclk
ad_connect aurora_user_clk aurora/user_clk
ad_connect aurora_xcvr/INTF0_RX_usrclk aurora/rxusrclk_in

# status and control

# GT reset recovery: pma_init is pulsed if gt_pll_lock stays low for 2^28
# up_clk cycles (2.7 s at 100 MHz, longer than the 1.3 s reset done timeout
# of the quad reset controller), and after every GT PRBS test

ad_ip_instance axi_aurora_status axi_aurora_status [list \
  ID 0 \
  NUM_OF_LANES 4 \
  PAYLOAD_CHECKER 1 \
  GT_PRBS_CTRL 1 \
  GT_RECOVERY 1 \
  GT_RECOVERY_WAIT_BITS 28 \
]

ad_connect aurora_user_clk axi_aurora_status/user_clk
ad_connect aurora_user_clk axi_aurora_status/gt_prbs_clk
ad_connect $sys_cpu_clk axi_aurora_status/init_clk

foreach p {channel_up lane_up soft_err hard_err} {
  ad_connect aurora/$p axi_aurora_status/$p
}

# the versal core has no clock manager of its own
ad_connect GND axi_aurora_status/mmcm_not_locked

# gt_pll_lock: all four channels run on the LCPLL of HSCLK0 (the LCPLL of
# HSCLK1 has no reference clock and never locks); like the gt_pll_lock of
# the UltraScale Aurora core, it also needs the TX and RX reset done of the
# interface

ad_ip_instance ilconcat aurora_gt_pll_lock_concat [list NUM_PORTS 3]
ad_ip_instance ilreduced_logic aurora_gt_pll_lock_and [list \
  C_SIZE 3 \
  C_OPERATION and \
]
ad_connect aurora_xcvr/QUAD0_hsclk0_lcplllock aurora_gt_pll_lock_concat/In0
ad_connect aurora_xcvr/INTF0_rst_tx_done_out aurora_gt_pll_lock_concat/In1
ad_connect aurora_xcvr/INTF0_rst_rx_done_out aurora_gt_pll_lock_concat/In2
ad_connect aurora_gt_pll_lock_concat/dout aurora_gt_pll_lock_and/Op1
ad_connect aurora_gt_pll_lock_and/Res axi_aurora_status/gt_pll_lock

ad_ip_instance ilconcat aurora_rx_resetdone_concat [list NUM_PORTS 4]
ad_ip_instance ilconcat aurora_tx_resetdone_concat [list NUM_PORTS 4]
for {set i 0} {$i < 4} {incr i} {
  ad_connect aurora_xcvr/INTF0_RX${i}_ch_rxresetdone aurora_rx_resetdone_concat/In$i
  ad_connect aurora_xcvr/INTF0_TX${i}_ch_txresetdone aurora_tx_resetdone_concat/In$i
}
ad_connect aurora_rx_resetdone_concat/dout axi_aurora_status/rx_reset_done
ad_connect aurora_tx_resetdone_concat/dout axi_aurora_status/tx_reset_done

# resets: pma_init resets the whole quad interface, reset_pb the core

ad_connect axi_aurora_status/pma_init aurora/pma_init
ad_connect axi_aurora_status/pma_init aurora_xcvr/INTF0_rst_all_in
ad_connect axi_aurora_status/reset_pb aurora/reset_pb
ad_connect aurora_xcvr/gtpowergood aurora/gt_powergood_in
ad_connect aurora_xcvr/INTF0_rst_tx_done_out aurora/tx_reset_done
ad_connect aurora_xcvr/INTF0_rst_rx_done_out aurora/rx_reset_done
ad_connect GND aurora/power_down
ad_connect GND aurora_xcvr/INTF0_rst_tx_pll_and_datapath_in
ad_connect GND aurora_xcvr/INTF0_rst_rx_pll_and_datapath_in
ad_connect GND aurora_xcvr/INTF0_rst_tx_datapath_in

# GT PRBS generator and checker of each channel (the patterns replace the
# aurora data while selected); the RX datapath resets that the core requests
# while it has no link are held off then, so they do not restart the
# checker. axi_aurora_status also holds reset_pb while a pattern is
# selected, and pulses pma_init when the select returns to 0.

for {set i 0} {$i < 4} {incr i} {
  ad_connect axi_aurora_status/gt_prbs_sel aurora_xcvr/INTF0_TX${i}_ch_txprbssel
  ad_connect axi_aurora_status/gt_prbs_sel aurora_xcvr/INTF0_RX${i}_ch_rxprbssel
  ad_connect axi_aurora_status/gt_prbs_force_err aurora_xcvr/INTF0_TX${i}_ch_txprbsforceerr
  ad_connect axi_aurora_status/gt_prbs_cnt_reset aurora_xcvr/INTF0_RX${i}_ch_rxprbscntreset
}

ad_ip_instance ilreduced_logic aurora_gt_prbs_on [list \
  C_SIZE 4 \
  C_OPERATION or \
]
ad_ip_instance ilvector_logic aurora_gt_prbs_off [list \
  C_SIZE 1 \
  C_OPERATION not \
]
ad_ip_instance ilvector_logic aurora_link_reset_gate [list \
  C_SIZE 1 \
  C_OPERATION and \
]
ad_connect axi_aurora_status/gt_prbs_sel aurora_gt_prbs_on/Op1
ad_connect aurora_gt_prbs_on/Res aurora_gt_prbs_off/Op1
ad_connect aurora/link_reset_out aurora_link_reset_gate/Op1
ad_connect aurora_gt_prbs_off/Res aurora_link_reset_gate/Op2
ad_connect aurora_link_reset_gate/Res aurora_xcvr/INTF0_rst_rx_datapath_in

# payload PRBS-31 generator and checker

ad_ip_instance aurora_prbs_gen_check aurora_payload [list \
  NUM_OF_LANES 4 \
]

ad_connect aurora_user_clk aurora_payload/clk
ad_connect aurora/sys_reset_out aurora_payload/rst
ad_connect aurora_payload/m_axis aurora/USER_DATA_S_AXIS_TX
ad_connect aurora/USER_DATA_M_AXIS_RX aurora_payload/s_axis

ad_connect aurora_payload/err_pulse axi_aurora_status/payload_err
ad_connect aurora_payload/word_valid axi_aurora_status/payload_valid
ad_connect aurora_payload/locked axi_aurora_status/payload_locked
ad_connect axi_aurora_status/payload_enable aurora_payload/enable
ad_connect axi_aurora_status/payload_inject_err aurora_payload/inject_err

# interconnect (0x44c00000 and 0x44d00000 are placed at 0xa4c00000 and
# 0xa4d00000 in the M_AXI_FPD aperture)

ad_cpu_interconnect 0x44C00000 aurora_xcvr
ad_cpu_interconnect 0x44D00000 axi_aurora_status
