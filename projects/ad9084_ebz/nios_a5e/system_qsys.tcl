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

## ADC FIFO depth in samples per converter
set adc_fifo_samples_per_converter [expr $ad_project_params(RX_KS_PER_CHANNEL)*1024]
## DAC FIFO depth in samples per converter
set dac_fifo_samples_per_converter [expr $ad_project_params(TX_KS_PER_CHANNEL)*1024]

source $ad_hdl_dir/projects/scripts/adi_pd.tcl
source $ad_hdl_dir/projects/common/nios_a5e/nios_a5e_system_qsys.tcl

# The JESD204 PHYs get their own reset sequencer (gts_reset_phy); the carrier's
# would be left with an unloaded o_pma_cu_clk, a Design Assistant IPC-40039
# critical violation.

remove_interface o_pma_cu_clk
remove_instance gts_reset

set jesd_mode $ad_project_params(JESD_MODE)

set jesd204_ref_clock [format {%.6f} $ad_project_params(REF_CLK_RATE)]
if {$jesd_mode == "64B66B"} {
  set syspll_freq [format {%.6f} [expr $ad_project_params(RX_LANE_RATE)*1000 / 32]]
} else {
  set syspll_freq [format {%.6f} [expr $ad_project_params(RX_LANE_RATE)*1000 / 20]]
}

set TRANSCEIVER_TYPE "GTS"

set HSCI_ENABLE 0
set ASYMMETRIC_A_B_MODE 0
set JESD_STATIC_CONFIG 1
set TPL_EXT_CTRL 1
set DO_EXT_CTRL 1
if [info exists ad_project_dir] {
  source ../../common/ad9084_ebz_qsys.tcl
} else {
  source ../common/ad9084_ebz_qsys.tcl
}

# In 8B10B mode the TX device clock is lane rate / 40 (337.5 MHz at 13.5 Gbps),
# too fast for the offload read address to reach every M20K of the buffer in
# one cycle.

set_instance_parameter_value $dac_data_offload_name {RD_ADDRESS_REGISTERED} {1}
set_instance_parameter_value apollo_tx_upack {PIPELINE_STAGES} {1}

# One instance per transceiver bank, each fed by that bank's own reference clock.
# A single PLL only ever brought up the bank whose refclk it was driven from,
# regardless of what UG 817660 section 4.4 says about reaching adjacent banks.

foreach pll {a b} {
  add_instance gts_pll_${pll} intel_systemclk_gts
  set_instance_parameter_value gts_pll_${pll} syspll_mod_0 {User Configuration}
  set_instance_parameter_value gts_pll_${pll} syspll_freq_mhz_0 $syspll_freq
  set_instance_parameter_value gts_pll_${pll} refclk_xcvr_freq_mhz_0 $jesd204_ref_clock

  add_interface gts_pll_${pll}_i_refclk_rdy conduit end
  add_interface gts_pll_${pll}_o_pll_lock   conduit end
  add_interface gts_pll_${pll}_refclk_xcvr  clock sink
  add_interface gts_pll_${pll}_o_syspll_c0  clock source

  set_interface_property gts_pll_${pll}_i_refclk_rdy EXPORT_OF gts_pll_${pll}.i_refclk_rdy
  set_interface_property gts_pll_${pll}_o_pll_lock   EXPORT_OF gts_pll_${pll}.o_pll_lock
  set_interface_property gts_pll_${pll}_refclk_xcvr  EXPORT_OF gts_pll_${pll}.refclk_xcvr
  set_interface_property gts_pll_${pll}_o_syspll_c0  EXPORT_OF gts_pll_${pll}.o_syspll_c0
}

# Internal 100 MHz clock exported, used by the GTS refclk reset state machine

add_instance sys_cpu_clk_bridge altera_clock_bridge
set_instance_parameter_value sys_cpu_clk_bridge {EXPLICIT_CLOCK_RATE} {100000000}
add_connection sys_clk.clk sys_cpu_clk_bridge.in_clk

add_interface sys_cpu_clk clock source
set_interface_property sys_cpu_clk EXPORT_OF sys_cpu_clk_bridge.out_clk

add_instance apollo_spi altera_avalon_spi
set_instance_parameter_value apollo_spi {clockPhase} {0}
set_instance_parameter_value apollo_spi {clockPolarity} {0}
set_instance_parameter_value apollo_spi {dataWidth} {8}
set_instance_parameter_value apollo_spi {masterSPI} {1}
set_instance_parameter_value apollo_spi {numberOfSlaves} {8}
set_instance_parameter_value apollo_spi {targetClockRate} {10000000.0}

add_connection sys_clk.clk_reset apollo_spi.reset
add_connection sys_clk.clk apollo_spi.clk
add_interface apollo_spi conduit end
set_interface_property apollo_spi EXPORT_OF apollo_spi.external

ad_cpu_interconnect 0x000EA000 apollo_spi.spi_control_port

ad_cpu_interrupt 18 apollo_spi.irq

set_instance_parameter_value axi_sysid_0 {ROM_ADDR_BITS} {10}
set_instance_parameter_value rom_sys_0 {ROM_ADDR_BITS} {10}
set_instance_parameter_value rom_sys_0 {PATH_TO_FILE} "$mem_init_sys_file_path/mem_init_sys.txt"

set sys_cstring "$ad_project_params(JESD_MODE)\
RX:RATE=$ad_project_params(RX_LANE_RATE)\
M=$ad_project_params(RX_JESD_M)\
L=$ad_project_params(RX_JESD_L)\
S=$ad_project_params(RX_JESD_S)\
NP=$ad_project_params(RX_JESD_NP)\
K=$ad_project_params(RX_JESD_K)\
LINKS=$ad_project_params(RX_NUM_LINKS)\
KS/CH=$ad_project_params(RX_KS_PER_CHANNEL)\
TX:RATE=$ad_project_params(TX_LANE_RATE)\
M=$ad_project_params(TX_JESD_M)\
L=$ad_project_params(TX_JESD_L)\
S=$ad_project_params(TX_JESD_S)\
NP=$ad_project_params(TX_JESD_NP)\
K=$ad_project_params(TX_JESD_K)\
LINKS=$ad_project_params(TX_NUM_LINKS)\
KS/CH=$ad_project_params(TX_KS_PER_CHANNEL)\
REF_CLK=$ad_project_params(REF_CLK_RATE)\
DEV_CLK=$ad_project_params(DEVICE_CLK_RATE)"

sysid_gen_sys_init_file sys_cstring 10
