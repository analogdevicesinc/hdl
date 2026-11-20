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

# AD9166-FMC-EBZ: carrier-independent part of the block design.
# The JESD204 TX chain (xcvr, link, transport, upack, DMA, data offload) is
# generic (sized by M/L/S/NP), shared with dac_fmc_ebz and ad916x_fmc, and
# comes from dac_fmc_ebz_bd.tcl.

source $ad_hdl_dir/projects/dac_fmc_ebz/common/dac_fmc_ebz_bd.tcl

# The EVAL-AD9166 PCB swaps P/N on lanes 4-7 (FPGA TXP -> SERDINx_N),
# the GTH re-inverts them: bits 4-7 = 0xF0
ad_ip_parameter util_dac_jesd204_xcvr CONFIG.TX_LANE_INVERT 240

# SPI for the FMC board (through the FXLA108 level translator)
# spi_csn [0] - FMC_CS1 (AD9166 DAC)
# spi_csn [1] - FMC_CS2 (HMC7044)
# spi_csn [2] - FMC_CS3 (ADF4372)
# spi_csn [3] - FMC_CS4 (AD9166 amplifier)

create_bd_port -dir I -from 3 -to 0 spi_fmc_csn_i
create_bd_port -dir O -from 3 -to 0 spi_fmc_csn_o
create_bd_port -dir I spi_fmc_clk_i
create_bd_port -dir O spi_fmc_clk_o
create_bd_port -dir I spi_fmc_sdo_i
create_bd_port -dir O spi_fmc_sdo_o
create_bd_port -dir I spi_fmc_sdi_i

# SPI at 100/8 = 12.5 MHz
ad_ip_instance axi_quad_spi axi_spi_fmc
ad_ip_parameter axi_spi_fmc CONFIG.C_USE_STARTUP 0
ad_ip_parameter axi_spi_fmc CONFIG.C_NUM_SS_BITS 4
ad_ip_parameter axi_spi_fmc CONFIG.C_SCK_RATIO 8
ad_ip_parameter axi_spi_fmc CONFIG.C_SPI_MODE 0
ad_ip_parameter axi_spi_fmc CONFIG.C_NUM_TRANSFER_BITS 8

ad_connect spi_fmc_csn_i axi_spi_fmc/ss_i
ad_connect spi_fmc_csn_o axi_spi_fmc/ss_o
ad_connect spi_fmc_clk_i axi_spi_fmc/sck_i
ad_connect spi_fmc_clk_o axi_spi_fmc/sck_o
ad_connect spi_fmc_sdo_i axi_spi_fmc/io0_i
ad_connect spi_fmc_sdo_o axi_spi_fmc/io0_o
ad_connect spi_fmc_sdi_i axi_spi_fmc/io1_i
ad_connect $sys_cpu_clk axi_spi_fmc/ext_spi_clk

ad_cpu_interconnect 0x45300000 axi_spi_fmc
ad_cpu_interrupt ps-9 mb-7 axi_spi_fmc/ip2intc_irpt
