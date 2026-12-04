###############################################################################
## Copyright (C) 2026 Analog Devices, Inc. All rights reserved.
## Short identifier: ADIJESD204
##
## The ADI JESD204 Core is released under the following license, which is
## different than all other HDL cores in this repository.
##
## Please read this, and understand the freedoms and responsibilities you have by
## using this source code/core.
##
## The JESD204 HDL, is copyright (C) 2016-2026 Analog Devices Inc.
##
## This core is free software, you can use run, copy, study, change, ask questions
## about and improve this core. Distribution of source, or resulting binaries
## (including those inside an FPGA or ASIC) require you to release the source of
## the entire project (excluding the system libraries provide by the
## tools/compiler/FPGA vendor). These are the terms of the GNU General Public
## License version 2 as published by the Free Software Foundation.
##
## This core  is distributed in the hope that it will be useful, but WITHOUT ANY
## WARRANTY; without even the implied warranty of MERCHANTABILITY or FITNESS FOR A
## PARTICULAR PURPOSE. See the GNU General Public License for more details.
##
## You should have received a copy of the GNU General Public License version 2
## along with this source code, and binary. If not, see
## <http://www.gnu.org/licenses/>.
##
## Commercial licenses (with commercial support) of this JESD204 core are also
## available under terms different than the General Public License (e.g. they do
## not require you to accompany any image (FPGA or ASIC) using the JESD204 core
## with any corresponding source code). For these alternate terms you must
## purchase a license from Analog Devices Technology Licensing Office. Users
## interested in such a license should contact jesd204-licensing@analog.com for
## more information. This commercial license is sub-licensable (if you purchase
## chips from Analog Devices, incorporate them into your PCB level product, and
## purchase a JESD204 license, end users of your product will also have a license
## to use this core in a commercial setting without releasing their source code).
##
## In addition, we kindly ask you to acknowledge ADI in any program, application
## or publication in which you use this JESD204 HDL core. (You are not required to
## do so; it is up to your common sense to decide whether you want to comply with
## this request or not.) For general publications, we suggest referencing: "The
## design and implementation of the JESD204 HDL Core used in this project is
## copyright (C) 2016-2026, Analog Devices, Inc."
###############################################################################


package require qsys 14.0
source ../../../scripts/adi_env.tcl
source ../../scripts/adi_ip_intel.tcl

ad_ip_create adi_jesd204_static_rx {ADI JESD204 Receive Static Configuration}
set_module_property INTERNAL true

ad_ip_files adi_jesd204_static_rx [list \
  adi_jesd204_static_rx.v \
  $ad_hdl_dir/library/jesd204/jesd204_rx_static_config/jesd204_rx_static_config.v \
  $ad_hdl_dir/library/common/ad_rst.v \
  $ad_hdl_dir/library/intel/common/up_rst_constr.sdc \
]

ad_ip_parameter NUM_LANES INTEGER 1
ad_ip_parameter NUM_LINKS INTEGER 1
ad_ip_parameter OCTETS_PER_FRAME INTEGER 1
ad_ip_parameter FRAMES_PER_MULTIFRAME INTEGER 32
ad_ip_parameter SCR INTEGER 1
ad_ip_parameter BUFFER_EARLY_RELEASE INTEGER 0
ad_ip_parameter LINK_MODE INTEGER 1
ad_ip_parameter SYSREF_DISABLE INTEGER 0
ad_ip_parameter LMFC_OFFSET INTEGER 0
ad_ip_parameter DATA_PATH_WIDTH INTEGER 4
ad_ip_parameter TPL_DATA_PATH_WIDTH INTEGER 4

add_interface core_clock clock end
add_interface_port core_clock core_clk clk Input 1

add_interface device_clock clock end
add_interface_port device_clock device_clk clk Input 1

add_interface core_reset_ext reset end
set_interface_property core_reset_ext associatedClock core_clock
add_interface_port core_reset_ext core_reset_ext reset Input 1

add_interface core_reset reset start
set_interface_property core_reset associatedClock core_clock
set_interface_property core_reset associatedResetSinks core_reset_ext
add_interface_port core_reset core_reset reset Output 1

add_interface device_reset reset start
set_interface_property device_reset associatedClock device_clock
set_interface_property device_reset associatedResetSinks core_reset_ext
add_interface_port device_reset device_reset reset Output 1

add_interface link_en conduit end
add_interface_port link_en link_en export Input 1

add_interface link_state conduit end
add_interface_port link_state link_state export Output 2

add_interface config conduit end
set_interface_property config associatedClock core_clock
set_interface_property config associatedReset core_reset

add_interface_port config core_cfg_lanes_disable lanes_disable Output NUM_LANES
add_interface_port config core_cfg_links_disable links_disable Output NUM_LINKS
add_interface_port config core_cfg_octets_per_multiframe octets_per_multiframe Output 10
add_interface_port config core_cfg_octets_per_frame octets_per_frame Output 8
add_interface_port config core_cfg_disable_scrambler disable_scrambler Output 1
add_interface_port config core_cfg_disable_char_replacement disable_char_replacement Output 1
add_interface_port config core_cfg_frame_align_err_threshold frame_align_err_threshold Output 8
add_interface_port config core_ctrl_err_statistics_reset err_statistics_reset Output 1
add_interface_port config core_ctrl_err_statistics_mask err_statistics_mask Output 7

add_interface device_config conduit end
set_interface_property device_config associatedClock device_clock
set_interface_property device_config associatedReset device_reset

add_interface_port device_config device_cfg_octets_per_multiframe octets_per_multiframe Output 10
add_interface_port device_config device_cfg_octets_per_frame octets_per_frame Output 8
add_interface_port device_config device_cfg_beats_per_multiframe beats_per_multiframe Output 8
add_interface_port device_config device_cfg_lmfc_offset lmfc_offset Output 8
add_interface_port device_config device_cfg_sysref_disable sysref_disable Output 1
add_interface_port device_config device_cfg_sysref_oneshot sysref_oneshot Output 1
add_interface_port device_config device_cfg_buffer_delay buffer_delay Output 8
add_interface_port device_config device_cfg_buffer_early_release buffer_early_release Output 1

add_interface status conduit end
set_interface_property status associatedClock core_clock
set_interface_property status associatedReset core_reset

add_interface_port status core_status_ctrl_state ctrl_state Input 2
add_interface_port status core_status_lane_cgs_state lane_cgs_state Input 2*NUM_LANES
add_interface_port status core_status_lane_emb_state lane_emb_state Input 3*NUM_LANES
add_interface_port status core_status_lane_ifs_ready lane_ifs_ready Input NUM_LANES
add_interface_port status core_status_lane_latency lane_latency Input 14*NUM_LANES
add_interface_port status core_status_lane_frame_align_err_cnt lane_frame_align_err_cnt Input 8*NUM_LANES
add_interface_port status core_status_err_statistics_cnt err_statistics_cnt Input 32*NUM_LANES
add_interface_port status status_synth_params0 synth_params0 Input 32
add_interface_port status status_synth_params1 synth_params1 Input 32
add_interface_port status status_synth_params2 synth_params2 Input 32

add_interface device_event conduit end
set_interface_property device_event associatedClock device_clock
set_interface_property device_event associatedReset device_reset

add_interface_port device_event device_event_sysref_alignment_error sysref_alignment_error Input 1
add_interface_port device_event device_event_sysref_edge sysref_edge Input 1

add_interface ilas_config conduit end
set_interface_property ilas_config associatedClock core_clock
set_interface_property ilas_config associatedReset core_reset

add_interface_port ilas_config core_ilas_config_addr addr Input 2*NUM_LANES
add_interface_port ilas_config core_ilas_config_data data Input 32*NUM_LANES
add_interface_port ilas_config core_ilas_config_valid valid Input NUM_LANES
