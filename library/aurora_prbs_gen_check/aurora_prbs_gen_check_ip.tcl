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

adi_ip_create aurora_prbs_gen_check
adi_ip_files aurora_prbs_gen_check [list \
  "aurora_prbs_gen_check.v" ]

adi_ip_properties_lite aurora_prbs_gen_check

set cc [ipx::current_core]

set_property display_name "Aurora PRBS-31 Payload Generator/Checker" $cc
set_property description "PRBS-31 payload generator and self-synchronizing checker for the Aurora 64B66B user interface" $cc
set_property company_url {https://analogdevicesinc.github.io/hdl/library/aurora_prbs_gen_check/index.html} $cc

set_property -dict [list \
  "value_validation_type" "range_long" \
  "value_validation_range_minimum" "1" \
  "value_validation_range_maximum" "16" \
] [ipx::get_user_parameters NUM_OF_LANES -of_objects $cc]

ipx::remove_all_bus_interface $cc

adi_add_bus "m_axis" "master" \
  "xilinx.com:interface:axis_rtl:1.0" \
  "xilinx.com:interface:axis:1.0" \
  [list \
    {"m_axis_tdata" "TDATA"} \
    {"m_axis_tvalid" "TVALID"} \
    {"m_axis_tready" "TREADY"} ]

adi_add_bus "s_axis" "slave" \
  "xilinx.com:interface:axis_rtl:1.0" \
  "xilinx.com:interface:axis:1.0" \
  [list \
    {"s_axis_tdata" "TDATA"} \
    {"s_axis_tvalid" "TVALID"} ]

ipx::infer_bus_interface clk xilinx.com:signal:clock_rtl:1.0 $cc
ipx::infer_bus_interface rst xilinx.com:signal:reset_rtl:1.0 $cc
ipx::associate_bus_interfaces -busif m_axis -clock clk $cc
ipx::associate_bus_interfaces -busif s_axis -clock clk $cc
ipx::associate_bus_interfaces -clock clk -reset rst $cc
set reset_polarity [ipx::add_bus_parameter "POLARITY" \
  [ipx::get_bus_interfaces rst -of_objects $cc]]
set_property value ACTIVE_HIGH $reset_polarity

set_property driver_value 0 [ipx::get_ports -filter "direction==in" -of_objects $cc]

ipx::create_xgui_files $cc
ipx::save_core $cc
