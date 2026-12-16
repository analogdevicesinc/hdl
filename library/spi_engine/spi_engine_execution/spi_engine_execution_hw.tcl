###############################################################################
## Copyright (C) 2020-2026 Analog Devices, Inc. All rights reserved.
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
source ../../scripts/adi_ip_intel.tcl

ad_ip_create spi_engine_execution {SPI Engine Execution}
set_module_property ELABORATION_CALLBACK p_elaboration
set_module_property VALIDATION_CALLBACK info_param_validate
ad_ip_files spi_engine_execution [list\
  spi_engine_execution.v \
  spi_engine_execution_shiftreg.v \
  spi_engine_execution_shiftreg_data_assemble.v \
  ../../common/ad_iddr.v]

# parameters

ad_ip_parameter NUM_OF_CS INTEGER 1
ad_ip_parameter DEFAULT_SPI_CFG INTEGER 0
ad_ip_parameter DEFAULT_CLK_DIV INTEGER 0
ad_ip_parameter DATA_WIDTH INTEGER 8
ad_ip_parameter NUM_OF_SDIO INTEGER 1
ad_ip_parameter SDO_DEFAULT INTEGER 0
ad_ip_parameter ECHO_SCLK INTEGER 0
ad_ip_parameter SDI_DELAY INTEGER 0 true {ALLOWED_RANGES {0:3}}
ad_ip_parameter DDR_EN INTEGER 0

adi_add_auto_fpga_spec_params

proc p_elaboration {} {

  set data_width [get_parameter_value DATA_WIDTH]
  set num_of_sdi [get_parameter_value NUM_OF_SDIO]
  set num_of_cs [get_parameter_value NUM_OF_CS]
  set ddr_en [get_parameter_value DDR_EN]
  set m_fpga_technology [get_parameter_value FPGA_TECHNOLOGY]

  global fpga_technology_list ;# defined by adi_add_auto_fpga_spec_params

  # 103 - stands for "Arria 10" see adi_intel_device_info_enc.tcl
  # Arria 10 and newer have no ALTDDIO_IN; the DDR input register is
  # implemented with the GPIO Intel FPGA IP (altera_gpio), instantiated by
  # name in ad_iddr.v (keep the FPGA_TECHNOLOGY condition in sync with it).
  #
  # Cyclone 10 (102) is left out on purpose: the technology list has a single
  # entry for it, so Cyclone 10 GX (20 nm, Arria 10 based, supported by
  # altera_gpio) and Cyclone 10 LP (needs ALTDDIO_IN) both get 102 and cannot
  # be told apart. FPGA_FAMILY is not used to select an implementation
  # anywhere in the library. Supporting Cyclone 10 GX needs separate GX/LP
  # entries in fpga_technology_list.
  if {$ddr_en == 1 && $m_fpga_technology >= 103} {

    # device family name matching the technology code
    foreach i $fpga_technology_list {
      if {[lindex $i 1] == $m_fpga_technology} {
        set m_device_family [lindex $i 0]
      }
    }

    add_hdl_instance spi_engine_iddr_gpio altera_gpio
    set_instance_parameter_value spi_engine_iddr_gpio {DEVICE_FAMILY} $m_device_family
    set_instance_parameter_value spi_engine_iddr_gpio {PIN_TYPE_GUI} {Input}
    set_instance_parameter_value spi_engine_iddr_gpio {SIZE} {1}
    set_instance_parameter_value spi_engine_iddr_gpio {gui_io_reg_mode} {DDIO}
    set_instance_parameter_value spi_engine_iddr_gpio {gui_areset_mode} {Clear}
  }

  # clock and reset interface

  ad_interface clock   clk     input 1
  ad_interface reset-n resetn  input 1 if_clk

  # offload active interface

  add_interface s_offload_active_ctrl conduit end
  add_interface_port s_offload_active_ctrl s_offload_active interconnect_dir input 1
  set_interface_property s_offload_active_ctrl associatedClock if_clk
  set_interface_property s_offload_active_ctrl associatedReset if_resetn

  # command interface

  add_interface cmd axi4stream end
  add_interface_port cmd cmd_ready tready output 1
  add_interface_port cmd cmd_valid tvalid input  1
  add_interface_port cmd cmd       tdata  input  16

  set_interface_property cmd associatedClock if_clk
  set_interface_property cmd associatedReset if_resetn

  # offload active interface

  add_interface s_offload_active_ctrl conduit end
  add_interface_port s_offload_active_ctrl s_offload_active interconnect_dir input 1
  set_interface_property s_offload_active_ctrl associatedClock if_clk
  set_interface_property s_offload_active_ctrl associatedReset if_resetn

  # SDO data interface

  add_interface sdo_data axi4stream end
  add_interface_port sdo_data sdo_data_ready  tready output 1
  add_interface_port sdo_data sdo_data_valid  tvalid input  1
  add_interface_port sdo_data sdo_data        tdata  input  $data_width

  set_interface_property sdo_data associatedClock if_clk
  set_interface_property sdo_data associatedReset if_resetn

  # SDI data interface

  add_interface sdi_data axi4stream start
  add_interface_port sdi_data sdi_data_ready  tready input  1
  add_interface_port sdi_data sdi_data_valid  tvalid output 1
  add_interface_port sdi_data sdi_data        tdata  output [expr $num_of_sdi * $data_width]

  set_interface_property sdi_data associatedClock if_clk
  set_interface_property sdi_data associatedReset if_resetn

  # SYNC data interface

  add_interface sync axi4stream start
  add_interface_port sync sync_valid  tvalid output  1
  add_interface_port sync sync_ready  tready input 1
  add_interface_port sync sync        tdata  output  8

  set_interface_property sync associatedClock if_clk
  set_interface_property sync associatedReset if_resetn

  # physical SPI interface

  ad_interface clock sclk output 1

  ad_interface signal sdo   output 1
  ad_interface signal sdo_t output 1
  ad_interface signal sdi   input  $num_of_sdi

  ad_interface signal cs output 1
  ad_interface signal three_wire output 1

}

