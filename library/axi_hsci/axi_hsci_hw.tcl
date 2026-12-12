###############################################################################
## Copyright (C) 2026 Analog Devices, Inc. All rights reserved.
### SPDX short identifier: ADIBSD
###############################################################################

package require qsys 14.0
package require quartus::device

source ../../scripts/adi_env.tcl
source ../scripts/adi_ip_intel.tcl
source $ad_hdl_dir/library/scripts/adi_intel_device_info_enc.tcl

ad_ip_create axi_hsci {ADI AXI HSCI Master} p_elaboration
set_module_property VALIDATION_CALLBACK info_param_validate

# hsci_master_regs_regs.sv includes the register package, which the other
# files import, so it has to be compiled first
ad_ip_files axi_hsci [list \
  hsci_master_regs_defs.vh \
  hsci_master_regs_regs.sv \
  axi4_lite.sv \
  $ad_hdl_dir/library/common/ad_rst.v \
  $ad_hdl_dir/library/intel/common/up_rst_constr.sdc \
  axi_hsci_constr.sdc \
  pulse_sync.v \
  lfsr15_8.v \
  hsci_mfrm_det.v \
  hsci_mlink_ctrl.sv \
  hsci_menc.sv \
  hsci_mdec.sv \
  hsci_mcore.v \
  hsci_tdpram.sv \
  hsci_master_logic.sv \
  hsci_master_axi_slave.sv \
  hsci_master_top.sv \
  axi_hsci.sv]

# parameters

ad_ip_parameter DEVICE STRING "" false [list \
  SYSTEM_INFO DEVICE \
  VISIBLE false \
]
adi_add_device_spec_param FPGA_TECHNOLOGY

proc p_elaboration {} {

  ad_ip_intf_s_axi s_axi_aclk s_axi_aresetn 18

  ad_interface clock hsci_pclk input 1

  ad_interface signal hsci_menc_clk  output 8 export
  ad_interface signal hsci_mosi_data output 8 export
  ad_interface signal hsci_miso_data input  8 export

  ad_interface signal hsci_pll_reset      output 1 export
  ad_interface signal hsci_rst_seq_done   input  1 export
  ad_interface signal hsci_pll_locked     input  1 export
  ad_interface signal hsci_vtc_rdy_bsc_tx input  1 export
  ad_interface signal hsci_dly_rdy_bsc_tx input  1 export
  ad_interface signal hsci_vtc_rdy_bsc_rx input  1 export
  ad_interface signal hsci_dly_rdy_bsc_rx input  1 export
}
