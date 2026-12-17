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

source $ad_hdl_dir/projects/common/zcu102/zcu102_system_bd.tcl
source $ad_hdl_dir/projects/scripts/adi_pd.tcl

set LANE_RATE $ad_project_params(LANE_RATE)

if {[lsearch -exact {6.25 10.3125 12.5} $LANE_RATE] < 0} {
  error "LANE_RATE $LANE_RATE is not supported (6.25, 10.3125 or 12.5)"
}

# system ID

ad_ip_parameter axi_sysid_0 CONFIG.ROM_ADDR_BITS 9
ad_ip_parameter rom_sys_0 CONFIG.PATH_TO_FILE "$mem_init_sys_file_path/mem_init_sys.txt"
ad_ip_parameter rom_sys_0 CONFIG.ROM_ADDR_BITS 9

sysid_gen_sys_init_file "LANE_RATE=$LANE_RATE"

# Two independent 1-lane Aurora 64B66B links on GTH quad 230 (X1Y3):
#   A: SFP0 (GTHE4_CHANNEL_X1Y12), B: SFP1 (GTHE4_CHANNEL_X1Y13)
# The reference clock is the 156.25 MHz Si570 (U56) on MGTREFCLK0 of the quad.
# Core A includes the shared logic (reference clock buffer, QPLL, user clocks);
# core B uses them, so a reset of A also resets B.

# external ports

create_bd_intf_port -mode Slave -vlnv xilinx.com:interface:diff_clock_rtl:1.0 sfp_refclk
set_property CONFIG.FREQ_HZ 156250000 [get_bd_intf_ports sfp_refclk]

foreach c {a b} {
  create_bd_port -dir I -from 0 -to 0 sfp_${c}_rx_p
  create_bd_port -dir I -from 0 -to 0 sfp_${c}_rx_n
  create_bd_port -dir O -from 0 -to 0 sfp_${c}_tx_p
  create_bd_port -dir O -from 0 -to 0 sfp_${c}_tx_n
}

# init_clk (also the DRP clock) must not be faster than the user clock
# (97.66 MHz at 6.25 Gbps), so it is 50 MHz at all lane rates

ad_ip_instance clk_wiz aurora_init_clk_wiz [list \
  PRIMITIVE MMCM \
  PRIM_SOURCE No_buffer \
  PRIM_IN_FREQ 100 \
  CLKOUT1_REQUESTED_OUT_FREQ 50 \
  RESET_TYPE ACTIVE_LOW \
  USE_LOCKED true \
]

ad_connect $sys_cpu_clk aurora_init_clk_wiz/clk_in1
ad_connect $sys_cpu_resetn aurora_init_clk_wiz/resetn
ad_connect aurora_init_clk aurora_init_clk_wiz/clk_out1

foreach {c sl lane} {a 1 X1Y12 b 0 X1Y13} {

  ad_ip_instance aurora_64b66b aurora_${c} [list \
    C_GT_TYPE GTH \
  ]
  # the lane and reference clock settings depend on each other, set them at once
  set_property -dict [list \
    CONFIG.C_START_QUAD Quad_X1Y3 \
    CONFIG.C_START_LANE $lane \
    CONFIG.C_REFCLK_SOURCE MGTREFCLK0_of_Quad_X1Y3 \
    CONFIG.C_AURORA_LANES 1 \
    CONFIG.C_LINE_RATE $LANE_RATE \
    CONFIG.C_REFCLK_FREQUENCY 156.25 \
    CONFIG.interface_mode Streaming \
    CONFIG.SupportLevel $sl \
    CONFIG.TransceiverControl true \
    CONFIG.drp_mode Native \
    CONFIG.DRP_FREQ 50.0000 \
  ] [get_bd_cells aurora_${c}]

  # transceiver control and eye scan (RX type, so the eye-scan engine is present)

  ad_ip_instance axi_adxcvr axi_aurora_${c}_xcvr [list \
    ID 0 \
    NUM_OF_LANES 1 \
    XCVR_TYPE 8 \
    QPLL_ENABLE 0 \
    TX_OR_RX_N 0 \
    LINK_MODE 2 \
    LPM_OR_DFE_N 0 \
    LINK_OWNER_EXT 1 \
  ]

  ad_ip_instance util_adxcvr_aurora util_aurora_${c}_xcvr [list \
    NUM_OF_LANES 1 \
    DRP_ADDR_WIDTH 10 \
    DRP_CLK_ASYNC 1 \
  ]

  ad_ip_instance axi_aurora_status axi_aurora_${c}_status [list \
    NUM_OF_LANES 1 \
    PAYLOAD_CHECKER 1 \
  ]

  ad_ip_instance aurora_prbs_gen_check aurora_${c}_payload [list \
    NUM_OF_LANES 1 \
  ]

  # serial lanes

  ad_connect sfp_${c}_rx_p aurora_${c}/rxp
  ad_connect sfp_${c}_rx_n aurora_${c}/rxn
  ad_connect sfp_${c}_tx_p aurora_${c}/txp
  ad_connect sfp_${c}_tx_n aurora_${c}/txn

  # clocks

  ad_connect aurora_init_clk aurora_${c}/init_clk
  ad_connect aurora_init_clk util_aurora_${c}_xcvr/drp_clk
  ad_connect aurora_init_clk axi_aurora_${c}_status/init_clk
  ad_connect aurora_a/user_clk_out util_aurora_${c}_xcvr/tx_clk
  ad_connect aurora_${c}/gt_rxusrclk_out util_aurora_${c}_xcvr/rx_clk
  ad_connect aurora_a/user_clk_out axi_aurora_${c}_status/user_clk
  ad_connect aurora_a/user_clk_out aurora_${c}_payload/clk
  ad_connect aurora_${c}/sys_reset_out aurora_${c}_payload/rst

  # axi_adxcvr <-> transceiver adapter

  ad_connect $sys_cpu_clk util_aurora_${c}_xcvr/up_clk
  ad_connect $sys_cpu_resetn util_aurora_${c}_xcvr/up_rstn
  ad_connect axi_aurora_${c}_xcvr/up_es_0 util_aurora_${c}_xcvr/up_es_0
  ad_connect axi_aurora_${c}_xcvr/up_ch_0 util_aurora_${c}_xcvr/up_ch_0

  # transceiver adapter <-> aurora core

  ad_connect util_aurora_${c}_xcvr/gt0_drp aurora_${c}/GT0_DRP
  foreach p {loopback gt_txprbssel gt_rxprbssel gt_txprbsforceerr gt_rxdfelpmreset \
      gt_rxprbscntreset gt_eyescanreset gt_rxlpmen gt_txdiffctrl \
      gt_txpostcursor gt_txprecursor} {
    ad_connect util_aurora_${c}_xcvr/$p aurora_${c}/$p
  }
  foreach p {gt_rxprbserr gt_rxresetdone gt_txresetdone gt_pll_lock} {
    ad_connect aurora_${c}/$p util_aurora_${c}_xcvr/$p
  }

  # payload generator/checker

  ad_connect aurora_${c}_payload/m_axis aurora_${c}/USER_DATA_S_AXIS_TX
  ad_connect aurora_${c}/USER_DATA_M_AXIS_RX aurora_${c}_payload/s_axis

  # status

  foreach p {channel_up lane_up soft_err hard_err gt_pll_lock} {
    ad_connect aurora_${c}/$p axi_aurora_${c}_status/$p
  }
  ad_connect aurora_a/mmcm_not_locked_out axi_aurora_${c}_status/mmcm_not_locked
  ad_connect aurora_${c}/gt_rxresetdone axi_aurora_${c}_status/rx_reset_done
  ad_connect aurora_${c}/gt_txresetdone axi_aurora_${c}_status/tx_reset_done
  ad_connect aurora_${c}_payload/err_pulse axi_aurora_${c}_status/payload_err
  ad_connect aurora_${c}_payload/word_valid axi_aurora_${c}_status/payload_valid
  ad_connect aurora_${c}_payload/locked axi_aurora_${c}_status/payload_locked
  ad_connect axi_aurora_${c}_status/payload_enable aurora_${c}_payload/enable
  ad_connect axi_aurora_${c}_status/payload_inject_err aurora_${c}_payload/inject_err
}

# core A owns the reference clock, the QPLL and the user clocks

connect_bd_intf_net [get_bd_intf_ports sfp_refclk] [get_bd_intf_pins aurora_a/GT_DIFF_REFCLK1]
ad_connect aurora_a/gt_refclk1_out aurora_b/refclk1_in
ad_connect aurora_a/user_clk_out aurora_b/user_clk
ad_connect aurora_a/sync_clk_out aurora_b/sync_clk
ad_connect aurora_a/mmcm_not_locked_out aurora_b/mmcm_not_locked

# the QPLL is used above 6.25 Gbps (the CPLL of each channel at 6.25 Gbps)

foreach {o i} { \
    gt_qpllclk_quad1_out gt_qpllclk_quad1_in \
    gt_qpllrefclk_quad1_out gt_qpllrefclk_quad1_in \
    gt_qplllock_quad1_out gt_qplllock_quad1_in \
    gt_qpllrefclklost_quad1_out gt_qpllrefclklost_quad1} {
  if {[get_bd_pins -quiet aurora_a/$o] ne ""} {
    ad_connect aurora_a/$o aurora_b/$i
  }
}

# resets: pma_init (init_clk) and reset_pb (user_clk) from the status cores;
# A is also held in pma_init until the init clock is locked, B follows A

ad_ip_instance util_vector_logic aurora_init_clk_unlocked [list \
  C_SIZE 1 \
  C_OPERATION {not} \
]
ad_connect aurora_init_clk_wiz/locked aurora_init_clk_unlocked/Op1

ad_ip_instance util_vector_logic aurora_a_pma_init_or [list \
  C_SIZE 1 \
  C_OPERATION {or} \
]
ad_connect axi_aurora_a_status/pma_init aurora_a_pma_init_or/Op1
ad_connect aurora_init_clk_unlocked/Res aurora_a_pma_init_or/Op2
ad_connect aurora_a_pma_init_or/Res aurora_a/pma_init
ad_connect axi_aurora_a_status/reset_pb aurora_a/reset_pb

ad_ip_instance util_vector_logic aurora_b_pma_init_or [list \
  C_SIZE 1 \
  C_OPERATION {or} \
]
ad_connect axi_aurora_b_status/pma_init aurora_b_pma_init_or/Op1
ad_connect aurora_a/gt_reset_out aurora_b_pma_init_or/Op2
ad_connect aurora_b_pma_init_or/Res aurora_b/pma_init

ad_ip_instance util_vector_logic aurora_b_reset_pb_or [list \
  C_SIZE 1 \
  C_OPERATION {or} \
]
ad_connect axi_aurora_b_status/reset_pb aurora_b_reset_pb_or/Op1
ad_connect aurora_a/sys_reset_out aurora_b_reset_pb_or/Op2
ad_connect aurora_b_reset_pb_or/Res aurora_b/reset_pb

# interconnects

ad_cpu_interconnect 0x84A60000 axi_aurora_a_xcvr
ad_cpu_interconnect 0x84A80000 axi_aurora_b_xcvr
ad_cpu_interconnect 0x84AA0000 axi_aurora_a_status
ad_cpu_interconnect 0x84AB0000 axi_aurora_b_status

# eye-scan data to DDR

ad_mem_hp0_interconnect $sys_cpu_clk sys_ps8/S_AXI_HP0
ad_mem_hp0_interconnect $sys_cpu_clk axi_aurora_a_xcvr/m_axi
ad_mem_hp0_interconnect $sys_cpu_clk axi_aurora_b_xcvr/m_axi
