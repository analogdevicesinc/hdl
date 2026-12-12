###############################################################################
## Copyright (C) 2026 Analog Devices, Inc. All rights reserved.
### SPDX short identifier: ADIBSD
###############################################################################

package require qsys 14.0
package require quartus::device

source ../../scripts/adi_env.tcl
source ../scripts/adi_ip_intel.tcl
source $ad_hdl_dir/library/scripts/adi_intel_device_info_enc.tcl

ad_ip_create axi_adf4030 {ADI AXI ADF4030} p_elaboration
set_module_property VALIDATION_CALLBACK info_param_validate

ad_ip_files axi_adf4030 [list \
  $ad_hdl_dir/library/common/up_axi.v \
  $ad_hdl_dir/library/common/ad_rst.v \
  $ad_hdl_dir/library/util_cdc/sync_bits.v \
  $ad_hdl_dir/library/util_cdc/sync_data.v \
  $ad_hdl_dir/library/util_cdc/sync_event.v \
  $ad_hdl_dir/library/intel/common/up_rst_constr.sdc \
  axi_adf4030_constr.sdc \
  bsync_generator.sv \
  trigger_channel.sv \
  trigger_bsync_stretcher.sv \
  axi_adf4030_regmap.sv \
  axi_adf4030.sv]

# parameters

ad_ip_parameter ID INTEGER 0
ad_ip_parameter CHANNEL_COUNT INTEGER 1 true [list \
  DISPLAY_NAME "Number of trigger channels" \
  ALLOWED_RANGES {1:8} \
]
# The stretcher clocks a register on BSYNC, which has no Intel constraints yet
ad_ip_parameter TRIGGER_STRETCH INTEGER 0 true [list \
  DISPLAY_NAME "Stretch the trigger to the next BSYNC edge" \
  ALLOWED_RANGES {0} \
]
ad_ip_parameter SYSREF_REGEN INTEGER 0 true [list \
  DISPLAY_NAME "Regenerate SYSREF from the BSYNC counter" \
  ALLOWED_RANGES {0:1} \
]

ad_ip_parameter DEVICE STRING "" false [list \
  SYSTEM_INFO DEVICE \
  VISIBLE false \
]
adi_add_device_spec_param FPGA_TECHNOLOGY
adi_add_device_spec_param FPGA_FAMILY

proc p_elaboration {} {

  ad_ip_intf_s_axi s_axi_aclk s_axi_aresetn 10

  ad_interface clock device_clk input 1

  ad_interface signal bsync_in input 1 export
  ad_interface signal trigger input 1 export
  ad_interface signal sysref output 1 export
  ad_interface signal trig_channel output [get_parameter_value CHANNEL_COUNT] export
  ad_interface signal trig_request_out output 1 export

  # Xilinx-only bidirectional pad, unused on Intel
  ad_interface signal bsync_p bidir 1 export
  ad_interface signal bsync_n bidir 1 export
  set_interface_property if_bsync_p ENABLED false
  set_interface_property if_bsync_n ENABLED false
}
