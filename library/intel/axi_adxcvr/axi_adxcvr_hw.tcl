###############################################################################
## Copyright (C) 2016-2026 Analog Devices, Inc. All rights reserved.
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

package require qsys 14.0
package require quartus::device

source ../../../scripts/adi_env.tcl
source $ad_hdl_dir/library/scripts/adi_ip_intel.tcl

set_module_property NAME axi_adxcvr
set_module_property DESCRIPTION "AXI ADXCVR Core"
set_module_property VERSION 1.0
set_module_property GROUP "Analog Devices"
set_module_property DISPLAY_NAME axi_adxcvr
set_module_property ELABORATION_CALLBACK p_axi_adxcvr
set_module_property VALIDATION_CALLBACK info_param_validate

# files

ad_ip_files axi_adxcvr [list \
  $ad_hdl_dir/library/common/up_axi.v \
  axi_adxcvr_up.v \
  axi_adxcvr.v \
  adxcvr_gts_phy_reset.v \
  axi_adxcvr_constr.sdc \
  $ad_hdl_dir/library/util_cdc/sync_bits.v \
  $ad_hdl_dir/library/util_cdc/util_cdc_constr.tcl \
]

# parameters

add_parameter ID INTEGER 0
set_parameter_property ID DISPLAY_NAME ID
set_parameter_property ID UNITS None
set_parameter_property ID HDL_PARAMETER true

add_parameter TX_OR_RX_N INTEGER 0
set_parameter_property TX_OR_RX_N DISPLAY_NAME TX_OR_RX_N
set_parameter_property TX_OR_RX_N UNITS None
set_parameter_property TX_OR_RX_N HDL_PARAMETER true

add_parameter NUM_OF_LANES INTEGER 4
set_parameter_property NUM_OF_LANES DISPLAY_NAME NUM_OF_LANES
set_parameter_property NUM_OF_LANES UNITS None
set_parameter_property NUM_OF_LANES HDL_PARAMETER true

# GTS only. Lanes that span more than one shoreline bank need one PHY instance
# per bank, and each instance carries its own reset/ready handshake.
add_parameter NUM_OF_PHYS INTEGER 1
set_parameter_property NUM_OF_PHYS DISPLAY_NAME NUM_OF_PHYS
set_parameter_property NUM_OF_PHYS UNITS None
set_parameter_property NUM_OF_PHYS ALLOWED_RANGES {1:4}
set_parameter_property NUM_OF_PHYS HDL_PARAMETER true

add_parameter RESET_FSM_EN INTEGER 0
set_parameter_property RESET_FSM_EN DISPLAY_NAME RESET_FSM_EN
set_parameter_property RESET_FSM_EN UNITS None
set_parameter_property RESET_FSM_EN ALLOWED_RANGES {0:1}
set_parameter_property RESET_FSM_EN HDL_PARAMETER true

# A PLL outside the transceiver generates the link clock (e.g. the gearbox link
# clock of an external PHY): its lock is part of the ready status.
add_parameter LINK_PLL_EN INTEGER 0
set_parameter_property LINK_PLL_EN DISPLAY_NAME LINK_PLL_EN
set_parameter_property LINK_PLL_EN UNITS None
set_parameter_property LINK_PLL_EN ALLOWED_RANGES {0:1}
set_parameter_property LINK_PLL_EN HDL_PARAMETER false

add_parameter EXT_CTRL INTEGER 0
set_parameter_property EXT_CTRL DISPLAY_NAME EXT_CTRL
set_parameter_property EXT_CTRL UNITS None
set_parameter_property EXT_CTRL ALLOWED_RANGES {0:1}
set_parameter_property EXT_CTRL HDL_PARAMETER true

adi_add_auto_fpga_spec_params

adi_add_device_spec_param XCVR_TYPE
adi_add_device_spec_param FPGA_VOLTAGE
set_parameter_property FPGA_VOLTAGE DISPLAY_UNITS mV
set_parameter_property FPGA_VOLTAGE_MANUAL DISPLAY_UNITS mV
adi_add_indep_spec_params_overwrite XCVR_TYPE
adi_add_indep_spec_params_overwrite FPGA_VOLTAGE

# axi4 slave interface

ad_ip_intf_s_axi s_axi_aclk s_axi_aresetn 12

# xcvr interface

ad_interface reset up_rst output 1 s_axi_clock
set_interface_property if_up_rst associatedResetSinks s_axi_reset

# name changes

proc p_axi_adxcvr {} {

  set fpga_technology [get_parameter_value FPGA_TECHNOLOGY]
  set m_tx_or_rx_n [get_parameter_value TX_OR_RX_N]
  set m_num_of_lanes [get_parameter_value NUM_OF_LANES]
  set m_num_of_phys [get_parameter_value NUM_OF_PHYS]
  set m_reset_fsm_en [get_parameter_value RESET_FSM_EN]
  set m_link_pll_en [get_parameter_value LINK_PLL_EN]
  set m_ext_ctrl [get_parameter_value EXT_CTRL]

  add_interface ext_resetn conduit end
  add_interface_port ext_resetn ext_resetn export Input 1
  add_interface ext_status conduit end
  set_interface_property ext_status associatedClock s_axi_clock
  add_interface_port ext_status ext_status export Output 1

  set_interface_property ext_resetn ENABLED [expr {$m_ext_ctrl != 0}]
  set_interface_property ext_status ENABLED [expr {$m_ext_ctrl != 0}]
  set_interface_property s_axi ENABLED [expr {$m_ext_ctrl == 0}]

  add_interface link_pll_locked conduit end
  add_interface_port link_pll_locked up_link_pll_locked export Input 1
  if {!$m_link_pll_en} {
    set_port_property up_link_pll_locked TERMINATION true
    set_port_property up_link_pll_locked TERMINATION_VALUE 1
  }

  if {$m_tx_or_rx_n} {
    set rx_tx "tx"
  } else {
    set rx_tx "rx"
  }

  # 105 = Agilex, see adi_intel_device_info_enc.tcl
  if {$fpga_technology == 105 || $fpga_technology == 106} {

    for {set i 0} {$i < $m_num_of_phys} {incr i} {

      if {$m_num_of_phys == 1} {
        set suffix ""
      } else {
        set suffix "_$i"
      }

      add_interface ready$suffix conduit end
      add_interface_port ready$suffix up_ready$suffix ${rx_tx}_ready input 1

      add_interface reset$suffix conduit start
      add_interface_port reset$suffix xcvr_reset$suffix ${rx_tx}_reset output 1

      add_interface reset_ack$suffix conduit end
      add_interface_port reset_ack$suffix up_reset_ack$suffix ${rx_tx}_reset_ack input 1

      if {$m_num_of_phys > 1} {
        set_port_property up_ready$suffix fragment_list "up_ready($i:$i)"
        set_port_property xcvr_reset$suffix fragment_list "xcvr_reset($i:$i)"
        set_port_property up_reset_ack$suffix fragment_list "up_reset_ack($i:$i)"
      }
    }

    if {$m_reset_fsm_en} {
      add_interface phy_status conduit end
      add_interface_port phy_status phy_reset_done ${rx_tx}_reset_done output $m_num_of_phys
      add_interface_port phy_status phy_ready ${rx_tx}_phy_ready output $m_num_of_phys
      add_interface_port phy_status phy_reset_ack ${rx_tx}_phy_reset_ack output $m_num_of_phys
    }

    if {$m_tx_or_rx_n == 0} {
      if {$fpga_technology == 105} {
        add_interface rx_lockedtodata conduit end
        add_interface_port rx_lockedtodata up_rx_lockedtodata rx_is_lockedtodata input $m_num_of_lanes
      } else {
        add_interface rx_lockedtodata conduit end
        add_interface_port rx_lockedtodata up_rx_lockedtodata o_rx_is_lockedtodata input $m_num_of_lanes
      }
    } else {
      if {$fpga_technology == 105} {
        add_interface core_pll_locked conduit end
        add_interface_port core_pll_locked up_pll_locked tx_pll_locked Input $m_num_of_lanes
      } else {
        add_interface core_pll_locked conduit end
        add_interface_port core_pll_locked up_pll_locked o_tx_pll_locked Input $m_num_of_lanes
      }
    }

  } else {

    add_interface core_pll_locked conduit end
    add_interface_port core_pll_locked up_pll_locked pll_locked Input 1

    if {$m_tx_or_rx_n == 1} {
      add_interface ready conduit end
      add_interface_port ready up_ready tx_ready input $m_num_of_lanes
    }

    if {$m_tx_or_rx_n == 0} {
      add_interface ready conduit end
      add_interface_port ready up_ready rx_ready input $m_num_of_lanes
    }
  }
}