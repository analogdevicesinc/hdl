###############################################################################
## Copyright (C) 2025 Analog Devices, Inc. All rights reserved.
### SPDX short identifier: ADIBSD
###############################################################################

# P2_IF - interface to the device QSPIM port (shared DGPIO pins)
#   0 - disabled
#   1 - SPI  (PS SPI1)
#   2 - QSPI (PL axi_quad_spi)
set P2_IF $ad_project_params(P2_IF)
puts "build parameter: P2_IF: $P2_IF"

# create debug ports
create_bd_port -dir O adc1_div_clk
create_bd_port -dir O adc2_div_clk
create_bd_port -dir O dac1_div_clk

create_bd_port -dir I ref_clk

create_bd_port -dir I tx_output_enable

create_bd_port -dir I mssi_sync

# adrv9001 interface
create_bd_port -dir I rx1_dclk_in_n
create_bd_port -dir I rx1_dclk_in_p
create_bd_port -dir I rx1_idata_in_n
create_bd_port -dir I rx1_idata_in_p
create_bd_port -dir I rx1_qdata_in_n
create_bd_port -dir I rx1_qdata_in_p
create_bd_port -dir I rx1_strobe_in_n
create_bd_port -dir I rx1_strobe_in_p

create_bd_port -dir I rx2_dclk_in_n
create_bd_port -dir I rx2_dclk_in_p
create_bd_port -dir I rx2_idata_in_n
create_bd_port -dir I rx2_idata_in_p
create_bd_port -dir I rx2_qdata_in_n
create_bd_port -dir I rx2_qdata_in_p
create_bd_port -dir I rx2_strobe_in_n
create_bd_port -dir I rx2_strobe_in_p

create_bd_port -dir O tx1_dclk_out_n
create_bd_port -dir O tx1_dclk_out_p
create_bd_port -dir I tx1_dclk_in_n
create_bd_port -dir I tx1_dclk_in_p
create_bd_port -dir O tx1_idata_out_n
create_bd_port -dir O tx1_idata_out_p
create_bd_port -dir O tx1_qdata_out_n
create_bd_port -dir O tx1_qdata_out_p
create_bd_port -dir O tx1_strobe_out_n
create_bd_port -dir O tx1_strobe_out_p

create_bd_port -dir O rx1_enable
create_bd_port -dir O rx2_enable
create_bd_port -dir O tx1_enable

create_bd_port -dir I gpio_rx1_enable_in
create_bd_port -dir I gpio_rx2_enable_in
create_bd_port -dir I gpio_tx1_enable_in

create_bd_port -dir I tdd_sync
create_bd_port -dir O tdd_sync_cntr

# qspi (the ports are always present, they are driven only when P2_IF=2)
create_bd_port -dir O qspi_csn_o
create_bd_port -dir I qspi_csn_i
create_bd_port -dir O qspi_clk_o
create_bd_port -dir I qspi_clk_i
create_bd_port -dir I qspi_sdi0_i
create_bd_port -dir O qspi_sdo0_o
create_bd_port -dir O qspi_sdt0_o
create_bd_port -dir I qspi_sdi1_i
create_bd_port -dir O qspi_sdo1_o
create_bd_port -dir O qspi_sdt1_o
create_bd_port -dir I qspi_sdi2_i
create_bd_port -dir O qspi_sdo2_o
create_bd_port -dir O qspi_sdt2_o
create_bd_port -dir I qspi_sdi3_i
create_bd_port -dir O qspi_sdo3_o
create_bd_port -dir O qspi_sdt3_o

# adrv9001

ad_ip_instance axi_adrv9001 axi_adrv910x
ad_ip_parameter axi_adrv910x CONFIG.RX1_CMOS_LVDS_N 0
ad_ip_parameter axi_adrv910x CONFIG.RX2_CMOS_LVDS_N 1
ad_ip_parameter axi_adrv910x CONFIG.TX1_CMOS_LVDS_N $ad_project_params(CMOS_LVDS_N)
ad_ip_parameter axi_adrv910x CONFIG.DISABLE_TX2_SSI 1
ad_ip_parameter axi_adrv910x CONFIG.COMMON_2R2T_SUPPORT 0

# dma for rx1

ad_ip_instance axi_dmac axi_adrv910x_rx1_dma
ad_ip_parameter axi_adrv910x_rx1_dma CONFIG.DMA_TYPE_SRC 2
ad_ip_parameter axi_adrv910x_rx1_dma CONFIG.DMA_TYPE_DEST 0
ad_ip_parameter axi_adrv910x_rx1_dma CONFIG.CYCLIC 0
ad_ip_parameter axi_adrv910x_rx1_dma CONFIG.SYNC_TRANSFER_START 1
ad_ip_parameter axi_adrv910x_rx1_dma CONFIG.AXI_SLICE_SRC 0
ad_ip_parameter axi_adrv910x_rx1_dma CONFIG.AXI_SLICE_DEST 0
ad_ip_parameter axi_adrv910x_rx1_dma CONFIG.DMA_2D_TRANSFER 0
ad_ip_parameter axi_adrv910x_rx1_dma CONFIG.DMA_DATA_WIDTH_SRC 32
ad_ip_parameter axi_adrv910x_rx1_dma CONFIG.CACHE_COHERENT $CACHE_COHERENCY

ad_ip_instance util_cpack2 util_adc_1_pack { \
  NUM_OF_CHANNELS 2 \
  SAMPLE_DATA_WIDTH 16 \
}

# dma for rx2

ad_ip_instance axi_dmac axi_adrv910x_rx2_dma
ad_ip_parameter axi_adrv910x_rx2_dma CONFIG.DMA_TYPE_SRC 2
ad_ip_parameter axi_adrv910x_rx2_dma CONFIG.DMA_TYPE_DEST 0
ad_ip_parameter axi_adrv910x_rx2_dma CONFIG.CYCLIC 0
ad_ip_parameter axi_adrv910x_rx2_dma CONFIG.SYNC_TRANSFER_START 1
ad_ip_parameter axi_adrv910x_rx2_dma CONFIG.AXI_SLICE_SRC 0
ad_ip_parameter axi_adrv910x_rx2_dma CONFIG.AXI_SLICE_DEST 0
ad_ip_parameter axi_adrv910x_rx2_dma CONFIG.DMA_2D_TRANSFER 0
ad_ip_parameter axi_adrv910x_rx2_dma CONFIG.DMA_DATA_WIDTH_SRC 32
ad_ip_parameter axi_adrv910x_rx2_dma CONFIG.CACHE_COHERENT $CACHE_COHERENCY

ad_ip_instance util_cpack2 util_adc_2_pack { \
  NUM_OF_CHANNELS 2 \
  SAMPLE_DATA_WIDTH 16 \
}

# dma for tx1

ad_ip_instance axi_dmac axi_adrv910x_tx1_dma
ad_ip_parameter axi_adrv910x_tx1_dma CONFIG.DMA_TYPE_SRC 0
ad_ip_parameter axi_adrv910x_tx1_dma CONFIG.DMA_TYPE_DEST 1
ad_ip_parameter axi_adrv910x_tx1_dma CONFIG.CYCLIC 1
ad_ip_parameter axi_adrv910x_tx1_dma CONFIG.SYNC_TRANSFER_START 0
ad_ip_parameter axi_adrv910x_tx1_dma CONFIG.AXI_SLICE_SRC 0
ad_ip_parameter axi_adrv910x_tx1_dma CONFIG.AXI_SLICE_DEST 0
ad_ip_parameter axi_adrv910x_tx1_dma CONFIG.DMA_2D_TRANSFER 0
ad_ip_parameter axi_adrv910x_tx1_dma CONFIG.DMA_DATA_WIDTH_DEST 64
ad_ip_parameter axi_adrv910x_tx1_dma CONFIG.CACHE_COHERENT $CACHE_COHERENCY


ad_ip_instance util_upack2 util_dac_1_upack { \
  NUM_OF_CHANNELS 4 \
  SAMPLE_DATA_WIDTH 16 \
}

# ad9001 connections

ad_connect  $sys_iodelay_clk       axi_adrv910x/delay_clk
ad_connect  axi_adrv910x/adc_1_clk axi_adrv910x_rx1_dma/fifo_wr_clk
ad_connect  axi_adrv910x/adc_1_clk util_adc_1_pack/clk

ad_connect  axi_adrv910x/adc_2_clk axi_adrv910x_rx2_dma/fifo_wr_clk
ad_connect  axi_adrv910x/adc_2_clk util_adc_2_pack/clk

ad_connect  axi_adrv910x/dac_1_clk axi_adrv910x_tx1_dma/m_axis_aclk
ad_connect  axi_adrv910x/dac_1_clk util_dac_1_upack/clk


ad_connect ref_clk           axi_adrv910x/ref_clk

ad_connect tx_output_enable  axi_adrv910x/tx_output_enable

ad_connect mssi_sync         axi_adrv910x/mssi_sync_in

ad_connect rx1_dclk_in_n     axi_adrv910x/rx1_dclk_in_n_NC
ad_connect rx1_dclk_in_p     axi_adrv910x/rx1_dclk_in_p_dclk_in
ad_connect rx1_idata_in_n    axi_adrv910x/rx1_idata_in_n_idata0
ad_connect rx1_idata_in_p    axi_adrv910x/rx1_idata_in_p_idata1
ad_connect rx1_qdata_in_n    axi_adrv910x/rx1_qdata_in_n_qdata2
ad_connect rx1_qdata_in_p    axi_adrv910x/rx1_qdata_in_p_qdata3
ad_connect rx1_strobe_in_n   axi_adrv910x/rx1_strobe_in_n_NC
ad_connect rx1_strobe_in_p   axi_adrv910x/rx1_strobe_in_p_strobe_in

ad_connect rx2_dclk_in_n     axi_adrv910x/rx2_dclk_in_n_NC
ad_connect rx2_dclk_in_p     axi_adrv910x/rx2_dclk_in_p_dclk_in
ad_connect rx2_idata_in_n    axi_adrv910x/rx2_idata_in_n_idata0
ad_connect rx2_idata_in_p    axi_adrv910x/rx2_idata_in_p_idata1
ad_connect rx2_qdata_in_n    axi_adrv910x/rx2_qdata_in_n_qdata2
ad_connect rx2_qdata_in_p    axi_adrv910x/rx2_qdata_in_p_qdata3
ad_connect rx2_strobe_in_n   axi_adrv910x/rx2_strobe_in_n_NC
ad_connect rx2_strobe_in_p   axi_adrv910x/rx2_strobe_in_p_strobe_in

ad_connect tx1_dclk_out_n    axi_adrv910x/tx1_dclk_out_n_NC
ad_connect tx1_dclk_out_p    axi_adrv910x/tx1_dclk_out_p_dclk_out
ad_connect tx1_dclk_in_n     axi_adrv910x/tx1_dclk_in_n_NC
ad_connect tx1_dclk_in_p     axi_adrv910x/tx1_dclk_in_p_dclk_in
ad_connect tx1_idata_out_n   axi_adrv910x/tx1_idata_out_n_idata0
ad_connect tx1_idata_out_p   axi_adrv910x/tx1_idata_out_p_idata1
ad_connect tx1_qdata_out_n   axi_adrv910x/tx1_qdata_out_n_qdata2
ad_connect tx1_qdata_out_p   axi_adrv910x/tx1_qdata_out_p_qdata3
ad_connect tx1_strobe_out_n  axi_adrv910x/tx1_strobe_out_n_NC
ad_connect tx1_strobe_out_p  axi_adrv910x/tx1_strobe_out_p_strobe_out

ad_connect rx1_enable        axi_adrv910x/rx1_enable
ad_connect rx2_enable        axi_adrv910x/rx2_enable
ad_connect tx1_enable        axi_adrv910x/tx1_enable

ad_connect gpio_rx1_enable_in  axi_adrv910x/gpio_rx1_enable_in
ad_connect gpio_rx2_enable_in  axi_adrv910x/gpio_rx2_enable_in
ad_connect gpio_tx1_enable_in  axi_adrv910x/gpio_tx1_enable_in

ad_connect tdd_sync axi_adrv910x/tdd_sync
ad_connect tdd_sync_cntr axi_adrv910x/tdd_sync_cntr

# RX1_RX2 - CPACK - RX_DMA1
ad_connect  axi_adrv910x/adc_1_rst       util_adc_1_pack/reset
ad_connect  axi_adrv910x/adc_1_valid_i0  util_adc_1_pack/fifo_wr_en
ad_connect  axi_adrv910x/adc_1_enable_i0 util_adc_1_pack/enable_0
ad_connect  axi_adrv910x/adc_1_data_i0   util_adc_1_pack/fifo_wr_data_0
ad_connect  axi_adrv910x/adc_1_enable_q0 util_adc_1_pack/enable_1
ad_connect  axi_adrv910x/adc_1_data_q0   util_adc_1_pack/fifo_wr_data_1

ad_connect  axi_adrv910x/adc_1_dovf      util_adc_1_pack/fifo_wr_overflow

ad_connect util_adc_1_pack/packed_fifo_wr axi_adrv910x_rx1_dma/fifo_wr
ad_connect util_adc_1_pack/packed_sync axi_adrv910x_rx1_dma/sync

# RX2 - CPACK - RX_DMA2
ad_connect  axi_adrv910x/adc_2_rst       util_adc_2_pack/reset
ad_connect  axi_adrv910x/adc_2_valid_i0  util_adc_2_pack/fifo_wr_en
ad_connect  axi_adrv910x/adc_2_enable_i0 util_adc_2_pack/enable_0
ad_connect  axi_adrv910x/adc_2_data_i0   util_adc_2_pack/fifo_wr_data_0
ad_connect  axi_adrv910x/adc_2_enable_q0 util_adc_2_pack/enable_1
ad_connect  axi_adrv910x/adc_2_data_q0   util_adc_2_pack/fifo_wr_data_1

ad_connect  axi_adrv910x/adc_2_dovf       util_adc_2_pack/fifo_wr_overflow

ad_connect util_adc_2_pack/packed_fifo_wr axi_adrv910x_rx2_dma/fifo_wr
ad_connect util_adc_2_pack/packed_sync axi_adrv910x_rx2_dma/sync

# TX_DMA1 - UPACK - TX1
ad_connect  axi_adrv910x/dac_1_rst        util_dac_1_upack/reset
ad_connect  axi_adrv910x/dac_1_valid_i0   util_dac_1_upack/fifo_rd_en
ad_connect  axi_adrv910x/dac_1_enable_i0  util_dac_1_upack/enable_0
ad_connect  axi_adrv910x/dac_1_data_i0    util_dac_1_upack/fifo_rd_data_0
ad_connect  axi_adrv910x/dac_1_enable_q0  util_dac_1_upack/enable_1
ad_connect  axi_adrv910x/dac_1_data_q0    util_dac_1_upack/fifo_rd_data_1
ad_connect  axi_adrv910x/dac_1_enable_i1  util_dac_1_upack/enable_2
ad_connect  axi_adrv910x/dac_1_data_i1    util_dac_1_upack/fifo_rd_data_2
ad_connect  axi_adrv910x/dac_1_enable_q1  util_dac_1_upack/enable_3
ad_connect  axi_adrv910x/dac_1_data_q1    util_dac_1_upack/fifo_rd_data_3

ad_connect  axi_adrv910x_tx1_dma/m_axis   util_dac_1_upack/s_axis
ad_connect  axi_adrv910x/dac_1_dunf       util_dac_1_upack/fifo_rd_underflow

# QSPI controller (P2_IF=2)

if {$P2_IF == 2} {
  ad_ip_instance axi_quad_spi axi_quad_spi_ps2
  # C_SPI_MODE: 0 = standard, 2 = quad
  # C_TYPE_OF_AXI4_INTERFACE: 1 = performance enabled
  ad_ip_parameter axi_quad_spi_ps2 CONFIG.C_SPI_MEMORY 0
  ad_ip_parameter axi_quad_spi_ps2 CONFIG.C_SPI_MODE 2
  ad_ip_parameter axi_quad_spi_ps2 CONFIG.C_TYPE_OF_AXI4_INTERFACE 1
  ad_ip_parameter axi_quad_spi_ps2 CONFIG.C_USE_STARTUP 0
  ad_ip_parameter axi_quad_spi_ps2 CONFIG.C_NUM_SS_BITS 1
  ad_ip_parameter axi_quad_spi_ps2 CONFIG.C_SCK_RATIO 8

  ad_connect  sys_cpu_clk axi_quad_spi_ps2/ext_spi_clk
  ad_connect  qspi_csn_i  axi_quad_spi_ps2/ss_i
  ad_connect  qspi_csn_o  axi_quad_spi_ps2/ss_o
  ad_connect  qspi_clk_i  axi_quad_spi_ps2/sck_i
  ad_connect  qspi_clk_o  axi_quad_spi_ps2/sck_o
  for {set i 0} {$i < 4} {incr i} {
    ad_connect  qspi_sdi${i}_i axi_quad_spi_ps2/io${i}_i
    ad_connect  qspi_sdo${i}_o axi_quad_spi_ps2/io${i}_o
    ad_connect  qspi_sdt${i}_o axi_quad_spi_ps2/io${i}_t
  }
} else {
  ad_connect  GND qspi_csn_o
  ad_connect  GND qspi_clk_o
  for {set i 0} {$i < 4} {incr i} {
    ad_connect  GND qspi_sdo${i}_o
    ad_connect  VCC qspi_sdt${i}_o
  }
}

# interconnect

ad_cpu_interconnect 0x44A00000  axi_adrv910x
ad_cpu_interconnect 0x44A30000  axi_adrv910x_rx1_dma
ad_cpu_interconnect 0x44A40000  axi_adrv910x_rx2_dma
ad_cpu_interconnect 0x44A50000  axi_adrv910x_tx1_dma

if {$P2_IF == 2} {
  ad_cpu_interconnect 0x44A60000  axi_quad_spi_ps2
}

# memory interconnect

if {$CACHE_COHERENCY} {
  ad_mem_hpc0_interconnect $sys_cpu_clk sys_ps8/S_AXI_HPC0
  ad_mem_hpc0_interconnect $sys_cpu_clk axi_adrv910x_rx1_dma/m_dest_axi
  ad_mem_hpc0_interconnect $sys_cpu_clk axi_adrv910x_rx2_dma/m_dest_axi
  ad_mem_hpc0_interconnect $sys_cpu_clk axi_adrv910x_tx1_dma/m_src_axi
} else {
  ad_mem_hp1_interconnect $sys_cpu_clk sys_ps7/S_AXI_HP1
  ad_mem_hp1_interconnect $sys_cpu_clk axi_adrv910x_rx1_dma/m_dest_axi
  ad_mem_hp1_interconnect $sys_cpu_clk axi_adrv910x_rx2_dma/m_dest_axi
  ad_mem_hp1_interconnect $sys_cpu_clk axi_adrv910x_tx1_dma/m_src_axi
}

ad_connect $sys_cpu_resetn axi_adrv910x_rx1_dma/m_dest_axi_aresetn
ad_connect $sys_cpu_resetn axi_adrv910x_rx2_dma/m_dest_axi_aresetn
ad_connect $sys_cpu_resetn axi_adrv910x_tx1_dma/m_src_axi_aresetn

# interrupts

ad_cpu_interrupt ps-13 mb-12 axi_adrv910x_rx1_dma/irq
ad_cpu_interrupt ps-12 mb-11 axi_adrv910x_rx2_dma/irq
ad_cpu_interrupt ps-9  mb-6 axi_adrv910x_tx1_dma/irq

if {$P2_IF == 2} {
  ad_cpu_interrupt ps-8  mb-5 axi_quad_spi_ps2/ip2intc_irpt
}

# Connect debug ports
ad_connect  axi_adrv910x/adc_1_clk adc1_div_clk
ad_connect  axi_adrv910x/adc_2_clk adc2_div_clk
ad_connect  axi_adrv910x/dac_1_clk dac1_div_clk
