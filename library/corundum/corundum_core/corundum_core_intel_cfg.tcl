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

set build_date [clock seconds]
set git_hash 00000000
set git_tag ""
set tag_ver 0.0.1

puts "Build date: ${build_date}"
puts "Git hash: ${git_hash}"
puts "Git tag: ${git_tag}"

# Per-board IDs and core clock (the PTP clock is the core clock), and the
# line rate: eth_rate 10, 25, 40 or 100 (Gb/s)
if {![info exists board]} { set board fm87 }
if {![info exists eth_rate]} { set eth_rate 10 }
switch -- $board {
  fm87    { lassign {0x4362D0DD 0x0087 4 1} fpga_id board_device_id clk_num clk_denom }
  a5e     { lassign {0x0364F0DD 0x0A5E 16 3} fpga_id board_device_id clk_num clk_denom }
  default { error "board must be fm87 or a5e" }
}

# FW and board IDs
set fw_id [expr 0x00000000]
set fw_ver $tag_ver
set board_vendor_id [expr 0x1172]
set board_ver 1.0
set release_info [expr 0x00000000]

# FW ID block
set FPGA_ID [format "32'h%08x" [expr $fpga_id]]
set FW_ID [format "32'h%08x" $fw_id]
set FW_VER [format "32'h%02x%02x%02x%02x" {*}[split $fw_ver .-] 0 0 0 0]
set BOARD_ID [format "32'h%04x%04x" $board_vendor_id [expr $board_device_id]]
set BOARD_VER [format "32'h%02x%02x%02x%02x" {*}[split $board_ver .-] 0 0 0 0]
set BUILD_DATE  "32'd${build_date}"
set GIT_HASH  "32'h${git_hash}"
set RELEASE_INFO  [format "32'h%08x" $release_info]

# Board configuration
set  TDMA_BER_ENABLE "0"

# Sizes per upstream DK_DEV_AGF014EA fpga_25g/fpga_100g
# The DMA RAM is 2*AXI_DATA_WIDTH wide and must hold a 512-bit AXIS beat at 100G.
switch -- $eth_rate {
  10  { lassign {64 64 128 32768 65536 32768 32768} AXIS_DATA_WIDTH AXIS_SYNC_DATA_WIDTH \
          AXI_DATA_WIDTH TX_FIFO_DEPTH RX_FIFO_DEPTH TX_RAM_SIZE RX_RAM_SIZE }
  25  { lassign {64 128 128 32768 65536 32768 32768} AXIS_DATA_WIDTH AXIS_SYNC_DATA_WIDTH \
          AXI_DATA_WIDTH TX_FIFO_DEPTH RX_FIFO_DEPTH TX_RAM_SIZE RX_RAM_SIZE }
  40  { lassign {128 256 128 32768 65536 32768 32768} AXIS_DATA_WIDTH AXIS_SYNC_DATA_WIDTH \
          AXI_DATA_WIDTH TX_FIFO_DEPTH RX_FIFO_DEPTH TX_RAM_SIZE RX_RAM_SIZE }
  100 { lassign {512 512 512 131072 131072 131072 131072} AXIS_DATA_WIDTH AXIS_SYNC_DATA_WIDTH \
          AXI_DATA_WIDTH TX_FIFO_DEPTH RX_FIFO_DEPTH TX_RAM_SIZE RX_RAM_SIZE }
  default { error "eth_rate must be 10, 25, 40 or 100" }
}

# Structural configuration
set IF_COUNT "1"
set PORTS_PER_IF "1"
set PORT_COUNT "1"
set SCHED_PER_IF $PORTS_PER_IF
set PORT_MASK "0"

# Clock configuration
set CLK_PERIOD_NS_NUM $clk_num
set CLK_PERIOD_NS_DENOM $clk_denom
set PTP_CLK_PERIOD_NS_NUM $clk_num
set PTP_CLK_PERIOD_NS_DENOM $clk_denom

# PTP configuration
set PTP_CLOCK_PIPELINE "0"
set PTP_CLOCK_CDC_PIPELINE "0"
set PTP_SEPARATE_TX_CLOCK "0"
set PTP_SEPARATE_RX_CLOCK "0"
set PTP_PORT_CDC_PIPELINE "0"
set PTP_PEROUT_ENABLE "1"
set PTP_PEROUT_COUNT "1"

# Queue manager configuration
set EVENT_QUEUE_OP_TABLE_SIZE "32"
set TX_QUEUE_OP_TABLE_SIZE "32"
set RX_QUEUE_OP_TABLE_SIZE "32"
set CQ_OP_TABLE_SIZE "32"
set EQN_WIDTH "2"
set TX_QUEUE_INDEX_WIDTH "5"
set RX_QUEUE_INDEX_WIDTH "5"
set CQN_WIDTH [expr max($TX_QUEUE_INDEX_WIDTH, $RX_QUEUE_INDEX_WIDTH) + 1]
set TX_QUEUE_PIPELINE [expr 3 + max($TX_QUEUE_INDEX_WIDTH - 12, 0)]
set RX_QUEUE_PIPELINE [expr 3 + max($RX_QUEUE_INDEX_WIDTH - 12, 0)]
set EQ_PIPELINE "3"
set CQ_PIPELINE [expr 3 + max($CQN_WIDTH - 12, 0)]

# TX and RX engine configuration
set TX_DESC_TABLE_SIZE "32"
set RX_DESC_TABLE_SIZE "32"
set RX_INDIR_TBL_ADDR_WIDTH [expr min($RX_QUEUE_INDEX_WIDTH, 8)]

# Scheduler configuration
set TX_SCHEDULER_OP_TABLE_SIZE $TX_DESC_TABLE_SIZE
set TX_SCHEDULER_PIPELINE $TX_QUEUE_PIPELINE
set TDMA_INDEX_WIDTH "6"

# Interface configuration
set PTP_TS_ENABLE "1"
set PTP_TS_FMT_TOD "1"
set TX_CPL_FIFO_DEPTH "32"
set TX_CHECKSUM_ENABLE "1"
set RX_HASH_ENABLE "1"
set RX_CHECKSUM_ENABLE "1"
set PFC_ENABLE "0"
set LFC_ENABLE $PFC_ENABLE
set ENABLE_PADDING "1"
set ENABLE_DIC "1"
set MIN_FRAME_LENGTH "64"
set MAX_TX_SIZE "9214"
set MAX_RX_SIZE "9214"

# Application block configuration
set APP_ID "32'h00000000"
set APP_ENABLE "0"
set APP_CTRL_ENABLE "0"
set APP_DMA_ENABLE "0"
set APP_AXIS_DIRECT_ENABLE "0"
set APP_AXIS_SYNC_ENABLE "0"
set APP_AXIS_IF_ENABLE "0"
set APP_STAT_ENABLE "0"

# AXI DMA interface configuration
set AXI_ADDR_WIDTH 64
set AXI_ID_WIDTH 4

# DMA interface configuration
set DMA_IMM_ENABLE "0"
set DMA_IMM_WIDTH "32"
set DMA_LEN_WIDTH "16"
set DMA_TAG_WIDTH "16"
set RAM_ADDR_WIDTH [expr int(ceil(log(max($TX_RAM_SIZE, $RX_RAM_SIZE))/log(2)))]
set RAM_PIPELINE "2"
set AXI_DMA_MAX_BURST_LEN "16"

# AXI lite interface configuration (control)
set AXIL_CTRL_DATA_WIDTH 32
set AXIL_CTRL_ADDR_WIDTH 24
# Verilog literal for the generated .vh; the common default 0x0 is not one.
set RB_NEXT_PTR "32'h00001000"

# AXI lite interface configuration (application control)
set AXIL_APP_CTRL_DATA_WIDTH 32
set AXIL_APP_CTRL_ADDR_WIDTH 24


# Interrupt configuration
set IRQ_COUNT "8"

# Ethernet interface configuration
set AXIS_ETH_TX_PIPELINE "0"
set AXIS_ETH_TX_FIFO_PIPELINE "2"
set AXIS_ETH_TX_TS_PIPELINE "0"
set AXIS_ETH_RX_PIPELINE "0"
set AXIS_ETH_RX_FIFO_PIPELINE "2"
# Only feeds the AXIS_*_RX_USER_WIDTH_APP defaults (application block, unused);
# corundum_core_intel.v sets the core's own width. The corundum_common_cfg.tcl
# default parses as ENABLE ? WIDTH : (0 + 1) and yields 96.
set AXIS_RX_USER_WIDTH "97"

# Statistics counter subsystem
set STAT_ENABLE "0"
set STAT_DMA_ENABLE "0"
set STAT_AXI_ENABLE "0"
set STAT_INC_WIDTH "24"
set STAT_ID_WIDTH "12"
