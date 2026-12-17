###############################################################################
## Copyright (C) 2025 Analog Devices, Inc. All rights reserved.
### SPDX short identifier: ADIBSD
###############################################################################

source $ad_hdl_dir/projects/common/zcu102/zcu102_system_bd.tcl
source ../common/adrv910x_bd.tcl
source $ad_hdl_dir/projects/scripts/adi_pd.tcl

if { [expr $ad_project_params(CMOS_LVDS_N) == 0] } {
  ad_ip_parameter axi_adrv910x CONFIG.USE_RX_CLK_FOR_TX1 1
}

#system ID
ad_ip_parameter axi_sysid_0 CONFIG.ROM_ADDR_BITS 9
ad_ip_parameter rom_sys_0 CONFIG.PATH_TO_FILE "$mem_init_sys_file_path/mem_init_sys.txt"
ad_ip_parameter rom_sys_0 CONFIG.ROM_ADDR_BITS 9

if {$ad_project_params(CMOS_LVDS_N) == 0} {
  set ssi_string "LVDS"
} else {
  set ssi_string "CMOS"
}

# QSPIM interface description (the device is the SPI master)
switch $ad_project_params(P2_IF) {
  1 {set p2_string "SPI"}
  2 {set p2_string "QSPI"}
  default {set p2_string "NONE"}
}

set sys_cstring "$ssi_string\
P2_IF=$p2_string"

sysid_gen_sys_init_file $sys_cstring

set_property strategy Flow_RunPostRoutePhysOpt [get_runs impl_1]
