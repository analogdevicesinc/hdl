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

set AURORA_IBERT $ad_project_params(AURORA_IBERT)

if {[lsearch -exact {0 1} $AURORA_IBERT] < 0} {
  error "AURORA_IBERT $AURORA_IBERT is not supported (0 or 1)"
}

# system ID

ad_ip_parameter axi_sysid_0 CONFIG.ROM_ADDR_BITS 9
ad_ip_parameter rom_sys_0 CONFIG.PATH_TO_FILE "$mem_init_sys_file_path/mem_init_sys.txt"
ad_ip_parameter rom_sys_0 CONFIG.ROM_ADDR_BITS 9

sysid_gen_sys_init_file "LANE_RATE=$LANE_RATE AURORA_IBERT=$AURORA_IBERT"

# Two independent 1-lane Aurora 64B66B links on GTH quad 230 (X1Y3):
#   A: SFP0 (GTHE4_CHANNEL_X1Y12), B: SFP1 (GTHE4_CHANNEL_X1Y13)
# The reference clock is the 156.25 MHz Si570 (U56) on MGTREFCLK0 of the quad.
# Core A includes the shared logic (reference clock buffer, QPLL, user clocks);
# core B uses them, so a transceiver reset of A also resets B (see resets).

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

  # GT_RECOVERY: pulse pma_init if the transceiver reset helper latched a
  # PLL lock loss (gt_pll_lock low after a reference clock disturbance)

  ad_ip_instance axi_aurora_status axi_aurora_${c}_status [list \
    NUM_OF_LANES 1 \
    PAYLOAD_CHECKER 1 \
    GT_RECOVERY 1 \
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

  foreach p {loopback gt_txprbssel gt_rxprbssel gt_txprbsforceerr gt_rxdfelpmreset \
      gt_rxprbscntreset} {
    ad_connect util_aurora_${c}_xcvr/$p aurora_${c}/$p
  }
  if {$AURORA_IBERT == 0} {
    ad_connect util_aurora_${c}_xcvr/gt0_drp aurora_${c}/GT0_DRP
    foreach p {gt_eyescanreset gt_rxlpmen gt_txdiffctrl gt_txpostcursor \
        gt_txprecursor} {
      ad_connect util_aurora_${c}_xcvr/$p aurora_${c}/$p
    }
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

# optional In-System IBERT (Vivado Serial I/O Analyzer) on both transceivers,
# GT0 is A (X1Y12), GT1 is B (X1Y13); it owns the DRP ports and the eye-scan
# reset, and passes the equalizer and TX driver settings of the adapters
# through until the analyzer changes them

if {$AURORA_IBERT == 1} {

  ad_ip_instance in_system_ibert aurora_ibert [list \
    C_NUM_GT 2 \
    C_GTS_USED {X1Y12 X1Y13} \
    C_ENABLE_INPUT_PORTS 1 \
  ]

  ad_connect aurora_init_clk aurora_ibert/clk

  ad_ip_instance ilconcat aurora_ibert_drpclk [list \
    NUM_PORTS 2 \
  ]
  ad_connect aurora_init_clk aurora_ibert_drpclk/In0
  ad_connect aurora_init_clk aurora_ibert_drpclk/In1
  ad_connect aurora_ibert_drpclk/dout aurora_ibert/drpclk_i

  ad_ip_instance ilconcat aurora_ibert_rxoutclk [list \
    NUM_PORTS 2 \
  ]
  ad_connect aurora_a/gt_rxusrclk_out aurora_ibert_rxoutclk/In0
  ad_connect aurora_b/gt_rxusrclk_out aurora_ibert_rxoutclk/In1
  ad_connect aurora_ibert_rxoutclk/dout aurora_ibert/rxoutclk_i

  ad_connect aurora_ibert/rxrate_i GND

  ad_connect aurora_ibert/GT0_DRP aurora_a/GT0_DRP
  ad_connect aurora_ibert/GT1_DRP aurora_b/GT0_DRP

  # name width (per transceiver) adapter (input) or core (output) port

  foreach {p w a_p} { \
      rxlpmen 1 gt_rxlpmen \
      txdiffctrl 5 gt_txdiffctrl \
      txpostcursor 5 gt_txpostcursor \
      txprecursor 5 gt_txprecursor} {
    ad_ip_instance ilconcat aurora_ibert_${p}_in [list \
      NUM_PORTS 2 \
      IN0_WIDTH $w \
      IN1_WIDTH $w \
    ]
    ad_connect util_aurora_a_xcvr/$a_p aurora_ibert_${p}_in/In0
    ad_connect util_aurora_b_xcvr/$a_p aurora_ibert_${p}_in/In1
    ad_connect aurora_ibert_${p}_in/dout aurora_ibert/${p}_i
  }

  foreach {p w a_p} { \
      eyescanreset 1 gt_eyescanreset \
      rxrate 3 gt_rxrate \
      rxlpmen 1 gt_rxlpmen \
      txdiffctrl 5 gt_txdiffctrl \
      txpostcursor 5 gt_txpostcursor \
      txprecursor 5 gt_txprecursor} {
    foreach {c n} {a 0 b 1} {
      ad_ip_instance ilslice aurora_ibert_${p}_${c} [list \
        DIN_WIDTH [expr {2 * $w}] \
        DIN_FROM [expr {($n + 1) * $w - 1}] \
        DIN_TO [expr {$n * $w}] \
      ]
      ad_connect aurora_ibert/${p}_o aurora_ibert_${p}_${c}/Din
      ad_connect aurora_ibert_${p}_${c}/Dout aurora_${c}/$a_p
    }
  }
}

# resets: pma_init (init_clk) and reset_pb (user_clk) from the status cores;
# A is also held in pma_init until the init clock is locked.
#
# B inherits from A the reference clock buffer, the TX user clocks
# (user_clk_out, sync_clk_out and mmcm_not_locked_out) and, at 10.3125 and
# 12.5 Gbps, QPLL1. A transceiver reset of A (gt_reset_out, A's debounced
# pma_init) stops the TX user clocks of B and, with QPLL1, its PLL, so it is
# also a pma_init of B. reset_pb of B comes from its own status core and its
# own PRBS (below) only: the link resets of A (sys_reset_out, which follows
# A's hot-plug logic while A has no channel) do not reach B.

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

ad_ip_instance util_vector_logic aurora_b_pma_init_or [list \
  C_SIZE 1 \
  C_OPERATION {or} \
]
ad_connect axi_aurora_b_status/pma_init aurora_b_pma_init_or/Op1
ad_connect aurora_a/gt_reset_out aurora_b_pma_init_or/Op2
ad_connect aurora_b_pma_init_or/Res aurora_b/pma_init

# reset_pb of each core is also held while a GT PRBS is selected on it: the
# PRBS replaces the Aurora data, and the core's hot-plug logic would reset
# the RX data path (and with it the PRBS checker and its error counter)
# every 2^24 init_clk cycles

foreach c {a b} {
  ad_ip_instance util_vector_logic aurora_${c}_reset_pb_or [list \
    C_SIZE 1 \
    C_OPERATION {or} \
  ]
  ad_connect axi_aurora_${c}_status/reset_pb aurora_${c}_reset_pb_or/Op1
  ad_connect util_aurora_${c}_xcvr/prbs_active aurora_${c}_reset_pb_or/Op2
  ad_connect aurora_${c}_reset_pb_or/Res aurora_${c}/reset_pb
}

# interconnects

ad_cpu_interconnect 0x84A60000 axi_aurora_a_xcvr
ad_cpu_interconnect 0x84A80000 axi_aurora_b_xcvr
ad_cpu_interconnect 0x84AA0000 axi_aurora_a_status
ad_cpu_interconnect 0x84AB0000 axi_aurora_b_status

# eye-scan data to DDR

ad_mem_hp0_interconnect $sys_cpu_clk sys_ps8/S_AXI_HP0
ad_mem_hp0_interconnect $sys_cpu_clk axi_aurora_a_xcvr/m_axi
ad_mem_hp0_interconnect $sys_cpu_clk axi_aurora_b_xcvr/m_axi
