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


source $ad_hdl_dir/projects/scripts/adi_pd.tcl
source $ad_hdl_dir/projects/common/a5e/a5e_system_qsys.tcl
source $ad_hdl_dir/library/corundum/scripts/corundum_a5e_qsys.tcl

# The HPS user0 clock is 500 MHz / N, so the 187.5 MHz core clock (16/3 ns in
# corundum_core_params_a5e_10g.vh) comes from a fabric IOPLL.
add_instance sys_dma_pll altera_iopll
foreach {p v} {
  gui_reference_clock_frequency 100.0  gui_number_of_clocks 1
  gui_output_clock_frequency0 187.5  gui_pll_auto_reset 1
} { set_instance_parameter_value sys_dma_pll $p $v }
add_connection sys_clk.clk sys_dma_pll.refclk
add_connection sys_clk.clk_reset sys_dma_pll.reset
remove_connection sys_hps.h2f_user0_clk/sys_dma_clk.clk_in
add_connection sys_dma_pll.outclk0 sys_dma_clk.clk_in
set_instance_parameter_value sys_dma_clk {clockFrequency} {187500000.0}

ad_corundum_a5e $ad_project_params(ETH_PTP)

set_instance_parameter_value axi_sysid_0 {ROM_ADDR_BITS} {9}
set_instance_parameter_value rom_sys_0 {ROM_ADDR_BITS} {9}
set_instance_parameter_value rom_sys_0 {PATH_TO_FILE} "[pwd]/mem_init_sys.txt"

sysid_gen_sys_init_file "CORUNDUM 10GE[expr {$ad_project_params(ETH_PTP) ? { PTP} : {}}] SFP2"
