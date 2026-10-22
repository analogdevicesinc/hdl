###############################################################################
## Copyright (C) 2016-2018, 2021, 2026 Analog Devices, Inc. All rights reserved.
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

set script_dir [file dirname [info script]]

source "$script_dir/util_cdc_constr.tcl"

util_cdc_sync_data_constr {*|jesd204_up_rx:i_up_rx|sync_data:i_cdc_status}
util_cdc_sync_data_constr {*|jesd204_up_rx:i_up_rx|sync_data:i_cdc_cfg}
util_cdc_sync_event_constr {*|jesd204_up_sysref:i_up_sysref|sync_event:i_cdc_sysref_event}
util_cdc_sync_event_constr {*|sync_event:i_sync_frame_align_err}
util_cdc_sync_bits_constr {*|jesd204_up_rx:i_up_rx|jesd204_up_rx_lane:gen_lane[*].i_up_rx_lane|sync_bits:i_cdc_status_ready}

# set_max_skew?
set_false_path \
  -to [get_registers {*|jesd204_up_rx:i_up_rx|jesd204_up_rx_lane:gen_lane[*].i_up_rx_lane|up_status_latency[*]}]

util_cdc_sync_bits_constr {*|jesd204_up_rx:i_up_rx|jesd204_up_rx_lane:gen_lane[*].i_up_rx_lane|jesd204_up_ilas_mem:i_ilas_mem|sync_bits:i_cdc_ilas_ready}

# The ILAS memory is only read after i_cdc_ilas_ready reports it as captured
set_false_path \
  -from [get_registers -nowarn {*|jesd204_up_rx:i_up_rx|jesd204_up_rx_lane:gen_lane[*].i_up_rx_lane|jesd204_up_ilas_mem:i_ilas_mem|mem*}] \
  -to [get_registers {*|jesd204_up_rx:i_up_rx|jesd204_up_rx_lane:gen_lane[*].i_up_rx_lane|jesd204_up_ilas_mem:i_ilas_mem|up_rdata[*]}]

set_false_path \
  -to [get_pins -compatibility_mode {*|jesd204_up_common:i_up_common|up_core_reset_all|clrn}]

set_false_path \
  -from [get_registers {*|jesd204_up_common:i_up_common|up_core_reset_all}] \
  -to [get_registers {*|jesd204_up_common:i_up_common|core_reset_vector[*]}]

set_false_path \
  -from [get_registers {*|jesd204_up_common:i_up_common|up_core_reset_all}] \
  -to [get_registers {*|jesd204_up_common:i_up_common|core_reset_vector_dly[*]*}]

set_false_path \
  -from [get_registers {*|jesd204_up_common:i_up_common|up_core_reset_all}] \
  -to [get_registers {*|jesd204_up_common:i_up_common|device_reset_vector[*]}]

set_false_path \
  -from [get_registers {*|jesd204_up_common:i_up_common|up_core_reset_all}] \
  -to [get_registers {*|jesd204_up_common:i_up_common|device_reset_vector_dly[*]}]

set_false_path \
  -from [get_registers {*|jesd204_up_common:i_up_common|core_reset_vector_dly[0]*}] \
  -to [get_registers {*|jesd204_up_common:i_up_common|up_reset_synchronizer_vector[*]}]

set_false_path \
  -to [get_pins -compatibility_mode {*|jesd204_up_common:i_up_common|up_core_reset_ext_synchronizer_vector[*]|clrn}]

set_false_path \
  -from [get_registers {*|jesd204_up_common:i_up_common|up_cfg_*}] \
  -to [get_registers {*|jesd204_up_common:i_up_common|core_cfg_*}]

set_false_path \
  -from [get_registers {*|jesd204_up_common:i_up_common|up_cfg_*}] \
  -to [get_registers {*|jesd204_up_common:i_up_common|device_cfg_*}]

set_false_path \
  -from [get_registers {*|jesd204_up_rx:i_up_rx|up_cfg_*}] \
  -to [get_registers {*|jesd204_up_common:i_up_common|core_extra_cfg[*]}]

set_false_path \
  -from [get_registers {*|jesd204_up_rx:i_up_rx|up_cfg_*}] \
  -to [get_registers {*|jesd204_up_common:i_up_common|device_extra_cfg[*]}]

set_false_path \
  -from [get_registers {*|jesd204_up_sysref:i_up_sysref|up_cfg_*}] \
  -to [get_registers {*|jesd204_up_common:i_up_common|device_extra_cfg[*]}]
