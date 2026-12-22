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

package require qsys

source ../../../scripts/adi_env.tcl
source $ad_hdl_dir/library/scripts/adi_ip_intel.tcl
source $ad_hdl_dir/library/corundum/scripts/corundum_intel_eth_intf.tcl

# corundum_core_ip.tcl packages this core for Vivado; this is the Platform
# Designer packaging, with a per-board parameter set (corundum_core_params_*.vh).
ad_ip_create corundum_core "Corundum NIC core" corundum_core_elab

set fd [open $ad_hdl_dir/library/corundum/corundum_core/corundum_core_ip.tcl]
set core_ip_tcl [read $fd]
close $fd

# compiled only through corundum_core_intel.v, which defines their macros
set macro_files [list \
  $ad_hdl_dir/library/corundum/corundum_core/corundum_core.v \
  $ad_hdl_dir/../corundum/fpga/common/rtl/mqnic_core_axi.v \
  $ad_hdl_dir/../corundum/fpga/common/rtl/mqnic_core.v \
]

set core_files [list]
foreach f [lsort -unique [lmap {- f} [regexp -all -inline -line \
    {^\s*"\$ad_hdl_dir/([^"]*\.v)"} $core_ip_tcl] {set f}]] {
  if {[file tail $f] in {mqnic_core_axi.v mqnic_core.v}} {
    continue
  } elseif {[string match */lib/axis/rtl/axis_fifo.v $f]} {
    lappend core_files $ad_hdl_dir/../corundum/fpga/mqnic/DK_DEV_AGF014EA/fpga_100g/rtl/axis_fifo.v
  } else {
    lappend core_files $ad_hdl_dir/$f
  }
}

set ip_files [concat [list \
  corundum_core_intel.v \
  corundum_core_intel_constr.sdc \
  ptp_td_leaf.sdc \
  mqnic_app_custom_params.vh \
  mqnic_app_custom_ports.vh \
  $ad_hdl_dir/../corundum/fpga/lib/axis/syn/quartus_pro/axis_async_fifo.sdc \
] $core_files]

ad_ip_parameter BOARD STRING fm87 false {
  ALLOWED_RANGES {fm87 a5e}
  AFFECTS_GENERATION true
}
corundum_intel_eth_params
ad_ip_parameter AXI_DATA_WIDTH INTEGER 128 true { DERIVED true }
ad_ip_parameter AXI_STRB_WIDTH INTEGER 16 false { DERIVED true }
ad_ip_parameter BUILD_DATE INTEGER 0 true

proc corundum_core_params_file {} {
  global ad_hdl_dir
  set f corundum_core_params_[get_parameter_value BOARD]_[get_parameter_value ETH_RATE]g.vh
  return $ad_hdl_dir/library/corundum/corundum_core/$f
}

proc corundum_core_elab {} {
  corundum_intel_eth_derive
  if {![file exists [corundum_core_params_file]]} {
    send_message error "no [get_parameter_value BOARD] configuration at [get_parameter_value ETH_RATE]G"
  }
  set w [expr {[get_parameter_value ETH_RATE] == 100 ? 512 : 128}]
  set_parameter_value AXI_DATA_WIDTH $w
  set_parameter_value AXI_STRB_WIDTH [expr {$w / 8}]
}

# macro files go in as includes so they are not compiled on their own
proc corundum_core_fileset {entity} {
  global ip_files macro_files
  foreach f $ip_files {
    ad_ip_addfile corundum_core_intel $f
  }
  foreach f $macro_files {
    add_fileset_file [file tail $f] VERILOG_INCLUDE PATH $f
  }
  add_fileset_file corundum_core_params.vh VERILOG_INCLUDE PATH [corundum_core_params_file]
}

foreach {fileset kind} {quartus_synth QUARTUS_SYNTH quartus_sim SIM_VERILOG} {
  add_fileset $fileset $kind corundum_core_fileset ""
  set_fileset_property $fileset TOP_LEVEL corundum_core_intel
}

foreach clk {clk ptp_sample_clk} {
  add_interface $clk clock end
  add_interface_port $clk $clk clk Input 1
}
add_interface rst reset end
set_interface_property rst associatedClock clk
set_interface_property rst synchronousEdges DEASSERT
add_interface_port rst rst reset Input 1

add_interface s_axil axi4lite end
set_interface_property s_axil associatedClock clk
set_interface_property s_axil associatedReset rst
foreach {port role dir width} {
  s_axil_awaddr awaddr Input 24  s_axil_awprot awprot Input 3   s_axil_awvalid awvalid Input 1
  s_axil_awready awready Output 1 s_axil_wdata wdata Input 32   s_axil_wstrb wstrb Input 4
  s_axil_wvalid wvalid Input 1   s_axil_wready wready Output 1  s_axil_bresp bresp Output 2
  s_axil_bvalid bvalid Output 1  s_axil_bready bready Input 1   s_axil_araddr araddr Input 24
  s_axil_arprot arprot Input 3   s_axil_arvalid arvalid Input 1 s_axil_arready arready Output 1
  s_axil_rdata rdata Output 32   s_axil_rresp rresp Output 2    s_axil_rvalid rvalid Output 1
  s_axil_rready rready Input 1
} { add_interface_port s_axil $port $role $dir $width }

add_interface m_axi axi4 start
set_interface_property m_axi associatedClock clk
set_interface_property m_axi associatedReset rst
foreach {port role dir width} {
  m_axi_awid awid Output 4       m_axi_awaddr awaddr Output 32  m_axi_awlen awlen Output 8
  m_axi_awsize awsize Output 3   m_axi_awburst awburst Output 2 m_axi_awlock awlock Output 1
  m_axi_awcache awcache Output 4 m_axi_awprot awprot Output 3   m_axi_awvalid awvalid Output 1
  m_axi_awready awready Input 1  m_axi_wdata wdata Output AXI_DATA_WIDTH m_axi_wstrb wstrb Output AXI_STRB_WIDTH
  m_axi_wlast wlast Output 1     m_axi_wvalid wvalid Output 1   m_axi_wready wready Input 1
  m_axi_bid bid Input 4          m_axi_bresp bresp Input 2      m_axi_bvalid bvalid Input 1
  m_axi_bready bready Output 1   m_axi_arid arid Output 4       m_axi_araddr araddr Output 32
  m_axi_arlen arlen Output 8     m_axi_arsize arsize Output 3   m_axi_arburst arburst Output 2
  m_axi_arlock arlock Output 1   m_axi_arcache arcache Output 4 m_axi_arprot arprot Output 3
  m_axi_arvalid arvalid Output 1 m_axi_arready arready Input 1  m_axi_rid rid Input 4
  m_axi_rdata rdata Input AXI_DATA_WIDTH m_axi_rresp rresp Input 2  m_axi_rlast rlast Input 1
  m_axi_rvalid rvalid Input 1    m_axi_rready rready Output 1
} { add_interface_port m_axi $port $role $dir $width }

add_interface irq interrupt end
set_interface_property irq associatedAddressablePoint s_axil
set_interface_property irq associatedClock clk
set_interface_property irq associatedReset rst
add_interface_port irq irq irq Output 1

corundum_intel_eth_intf core
