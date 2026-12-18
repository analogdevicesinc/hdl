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

source ../../../scripts/adi_env.tcl
source $ad_hdl_dir/library/scripts/adi_ip_xilinx.tcl

global VIVADO_IP_LIBRARY

adi_ip_create util_adxcvr_aurora
adi_ip_files util_adxcvr_aurora [list \
  "$ad_hdl_dir/library/scripts/adi_xilinx_device_info_enc.tcl" \
  "$ad_hdl_dir/library/xilinx/util_adxcvr/util_adxcvr_drp_arb.v" \
  "util_adxcvr_aurora_constr.xdc" \
  "util_adxcvr_aurora_lane.v" \
  "util_adxcvr_aurora.v" ]

set_property used_in_simulation false [get_files $ad_hdl_dir/library/scripts/adi_xilinx_device_info_enc.tcl]
set_property used_in_synthesis false [get_files $ad_hdl_dir/library/scripts/adi_xilinx_device_info_enc.tcl]

adi_ip_properties_lite util_adxcvr_aurora

adi_init_bd_tcl
adi_ip_bd util_adxcvr_aurora "bd/bd.tcl"

adi_ip_add_core_dependencies [list \
  analog.com:$VIVADO_IP_LIBRARY:util_cdc:1.0 \
]

set cc [ipx::current_core]

set_property display_name "Transceiver adapter for externally owned GTs" $cc
set_property description "Connects axi_adxcvr to the transceivers of a core that owns them (Aurora 64B66B)" $cc
set_property company_url {https://analogdevicesinc.github.io/hdl/library/util_adxcvr_aurora/index.html} $cc

## parameters

set_property -dict [list \
  "value_validation_type" "range_long" \
  "value_validation_range_minimum" "1" \
  "value_validation_range_maximum" "16" \
] [ipx::get_user_parameters NUM_OF_LANES -of_objects $cc]

set_property -dict [list \
  "value_validation_type" "range_long" \
  "value_validation_range_minimum" "9" \
  "value_validation_range_maximum" "12" \
] [ipx::get_user_parameters DRP_ADDR_WIDTH -of_objects $cc]

set_property -dict [list \
  "value_validation_type" "pairs" \
  "value_validation_pairs" {"up_clk" "0" "drp_clk" "1"} \
] [ipx::get_user_parameters DRP_CLK_ASYNC -of_objects $cc]

## interfaces

ipx::remove_all_bus_interface $cc

ipx::infer_bus_interface up_clk xilinx.com:signal:clock_rtl:1.0 $cc
ipx::infer_bus_interface up_rstn xilinx.com:signal:reset_rtl:1.0 $cc
ipx::infer_bus_interface tx_clk xilinx.com:signal:clock_rtl:1.0 $cc
ipx::infer_bus_interface rx_clk xilinx.com:signal:clock_rtl:1.0 $cc
ipx::infer_bus_interface drp_clk xilinx.com:signal:clock_rtl:1.0 $cc

set_property driver_value 0 [ipx::get_ports -filter "direction==in" -of_objects $cc]

adi_if_infer_bus analog.com:interface:if_xcvr_cm slave up_cm_0 [list \
  "enb                 up_cm_enb_0         "\
  "addr                up_cm_addr_0        "\
  "wr                  up_cm_wr_0          "\
  "wdata               up_cm_wdata_0       "\
  "rdata               up_cm_rdata_0       "\
  "ready               up_cm_ready_0       "]

for {set n 0} {$n < 16} {incr n} {

  adi_if_infer_bus analog.com:interface:if_xcvr_cm slave up_es_${n} [list \
    "enb                 up_es_enb_${n}         "\
    "addr                up_es_addr_${n}        "\
    "wr                  up_es_wr_${n}          "\
    "wdata               up_es_wdata_${n}       "\
    "rdata               up_es_rdata_${n}       "\
    "reset               up_es_reset_${n}       "\
    "ready               up_es_ready_${n}       "]

  adi_if_infer_bus analog.com:interface:if_xcvr_ch slave up_ch_${n} [list \
    "pll_locked          up_ch_pll_locked_${n}  "\
    "rst                 up_ch_rst_${n}         "\
    "user_ready          up_ch_user_ready_${n}  "\
    "rst_done            up_ch_rst_done_${n}    "\
    "prbsforceerr        up_ch_prbsforceerr_${n}"\
    "prbssel             up_ch_prbssel_${n}     "\
    "prbscntreset        up_ch_prbscntreset_${n}"\
    "prbserr             up_ch_prbserr_${n}     "\
    "prbslocked          up_ch_prbslocked_${n}  "\
    "bufstatus           up_ch_bufstatus_${n}   "\
    "bufstatus_rst       up_ch_bufstatus_rst_${n}"\
    "lpm_dfe_n           up_ch_lpm_dfe_n_${n}   "\
    "rate                up_ch_rate_${n}        "\
    "sys_clk_sel         up_ch_sys_clk_sel_${n} "\
    "out_clk_sel         up_ch_out_clk_sel_${n} "\
    "tx_diffctrl         up_ch_tx_diffctrl_${n}  "\
    "tx_postcursor       up_ch_tx_postcursor_${n} "\
    "tx_precursor        up_ch_tx_precursor_${n} "\
    "loopback            up_ch_loopback_${n}    "\
    "enb                 up_ch_enb_${n}         "\
    "addr                up_ch_addr_${n}        "\
    "wr                  up_ch_wr_${n}          "\
    "wdata               up_ch_wdata_${n}       "\
    "rdata               up_ch_rdata_${n}       "\
    "ready               up_ch_ready_${n}       "]

  adi_if_infer_bus xilinx.com:interface:drp master gt${n}_drp [list \
    "DEN                 gt${n}_drpen           "\
    "DWE                 gt${n}_drpwe           "\
    "DADDR               gt${n}_drpaddr         "\
    "DI                  gt${n}_drpdi           "\
    "DO                  gt${n}_drpdo           "\
    "DRDY                gt${n}_drprdy          "]
}

ipx::associate_bus_interfaces -busif up_cm_0 -clock up_clk $cc
for {set n 0} {$n < 16} {incr n} {
  ipx::associate_bus_interfaces -busif up_es_${n} -clock up_clk $cc
  ipx::associate_bus_interfaces -busif up_ch_${n} -clock up_clk $cc
  ipx::associate_bus_interfaces -busif gt${n}_drp -clock drp_clk $cc
}

## lanes above NUM_OF_LANES

for {set n 1} {$n < 16} {incr n} {
  set_property enablement_dependency \
    "spirit:decode(id('MODELPARAM_VALUE.NUM_OF_LANES')) > $n" \
    [ipx::get_bus_interfaces up_es_${n} -of_objects $cc]
  set_property enablement_dependency \
    "spirit:decode(id('MODELPARAM_VALUE.NUM_OF_LANES')) > $n" \
    [ipx::get_bus_interfaces up_ch_${n} -of_objects $cc]
  set_property enablement_dependency \
    "spirit:decode(id('MODELPARAM_VALUE.NUM_OF_LANES')) > $n" \
    [ipx::get_bus_interfaces gt${n}_drp -of_objects $cc]
  foreach p [ipx::get_ports -filter "NAME =~ up_es_*_${n} || NAME =~ up_ch_*_${n} || NAME =~ gt${n}_drp*" -of_objects $cc] {
    set_property enablement_dependency \
      "spirit:decode(id('MODELPARAM_VALUE.NUM_OF_LANES')) > $n" $p
  }
}

adi_add_auto_fpga_spec_params
ipx::create_xgui_files $cc
ipx::save_core $cc
