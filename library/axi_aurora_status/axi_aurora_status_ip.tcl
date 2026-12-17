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

source ../../scripts/adi_env.tcl
source $ad_hdl_dir/library/scripts/adi_ip_xilinx.tcl

global VIVADO_IP_LIBRARY

adi_ip_create axi_aurora_status
adi_ip_files axi_aurora_status [list \
  "$ad_hdl_dir/library/common/up_axi.v" \
  "axi_aurora_status_constr.xdc" \
  "axi_aurora_status.v" ]

adi_ip_properties axi_aurora_status

adi_ip_add_core_dependencies [list \
  analog.com:$VIVADO_IP_LIBRARY:util_cdc:1.0 \
]

set_property PROCESSING_ORDER LATE [ipx::get_files axi_aurora_status_constr.xdc \
  -of_objects [ipx::get_file_groups -of_objects [ipx::current_core] \
  -filter {NAME =~ *synthesis*}]]

set cc [ipx::current_core]

set_property display_name "AXI Aurora Status" $cc
set_property description "Status, error counters and reset control of an Aurora 64B66B core" $cc
set_property company_url {https://analogdevicesinc.github.io/hdl/library/axi_aurora_status/index.html} $cc

set_property -dict [list \
  "value_validation_type" "range_long" \
  "value_validation_range_minimum" "1" \
  "value_validation_range_maximum" "16" \
] [ipx::get_user_parameters NUM_OF_LANES -of_objects $cc]

set_property -dict [list \
  "value_validation_type" "pairs" \
  "value_validation_pairs" {"Absent" "0" "Present" "1"} \
] [ipx::get_user_parameters PAYLOAD_CHECKER -of_objects $cc]

set_property -dict [list \
  "value_validation_type" "pairs" \
  "value_validation_pairs" {"Disabled" "0" "Enabled" "1"} \
] [ipx::get_user_parameters GT_PRBS_CTRL -of_objects $cc]

set_property -dict [list \
  "value_validation_type" "pairs" \
  "value_validation_pairs" {"Disabled" "0" "Enabled" "1"} \
] [ipx::get_user_parameters GT_RECOVERY -of_objects $cc]

foreach p {GT_RECOVERY_WAIT_BITS GT_RECOVERY_PULSE_BITS} {
  set_property -dict [list \
    "value_validation_type" "range_long" \
    "value_validation_range_minimum" "4" \
    "value_validation_range_maximum" "30" \
  ] [ipx::get_user_parameters $p -of_objects $cc]
}

ipx::infer_bus_interface user_clk xilinx.com:signal:clock_rtl:1.0 $cc
ipx::infer_bus_interface init_clk xilinx.com:signal:clock_rtl:1.0 $cc
ipx::infer_bus_interface gt_prbs_clk xilinx.com:signal:clock_rtl:1.0 $cc

foreach p {gt_prbs_clk gt_prbs_sel gt_prbs_cnt_reset gt_prbs_force_err} {
  set_property enablement_dependency \
    {spirit:decode(id('MODELPARAM_VALUE.GT_PRBS_CTRL')) = 1} \
    [ipx::get_ports $p -of_objects $cc]
}

set_property driver_value 0 [ipx::get_ports -filter "direction==in" -of_objects $cc]

ipx::create_xgui_files $cc
ipx::save_core $cc
