###############################################################################
## Copyright (C) 2025 Analog Devices, Inc. All rights reserved.
### SPDX short identifier: ADIBSD
###############################################################################

source ../../../scripts/adi_env.tcl
source $ad_hdl_dir/projects/scripts/adi_project_xilinx.tcl
source $ad_hdl_dir/projects/scripts/adi_board.tcl

# The get_env_param procedure retrieves parameter value from the environment if exists,
# other case returns the default value specified in its second parameter field.
#
#   How to use over-writable parameters from the environment:
#
#    e.g.
#      make CMOS_LVDS_N=0
#     or
#      make CMOS_LVDS_N=1
#
#
# Parameter description:
#   CMOS_LVDS_N - type of TX interface
#         0 - LVDS
#         1 - CMOS
#   P2_IF - interface to the device QSPIM port (shared DGPIO pins)
#         0 - disabled, the DGPIO pins are generic GPIOs (default)
#         1 - SPI,  PS SPI1 on dgpio_0 (MOSI), dgpio_1 (MISO), dgpio_12 (CS), dgpio_13 (SCLK)
#         2 - QSPI, PL AXI Quad SPI on dgpio_0..3 (SDIO), dgpio_12 (CS), dgpio_13 (SCLK)

# NOTE: RX1 is LVDS for WB and RX2 is CMOS for NB
#
set CMOS_LVDS_N [get_env_param CMOS_LVDS_N 1]
set P2_IF [get_env_param P2_IF 0]

adi_project adrv910x_zcu102 0 [list \
  CMOS_LVDS_N $CMOS_LVDS_N \
  P2_IF $P2_IF \
]

adi_project_files {} [list \
  "system_top.v" \
  "system_constr.xdc"\
  "$ad_hdl_dir/library/common/ad_iobuf.v" \
  "$ad_hdl_dir/projects/common/zcu102/zcu102_system_constr.xdc" ]

if {$CMOS_LVDS_N == 0} {
  adi_project_files {} [list \
    "lvds_constr.xdc" \
  ]
} else {
  adi_project_files {} [list \
    "cmos_constr.xdc" \
  ]
}

adi_project_run adrv910x_zcu102

