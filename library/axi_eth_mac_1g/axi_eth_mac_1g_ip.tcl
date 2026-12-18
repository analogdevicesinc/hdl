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

# ip

source ../../scripts/adi_env.tcl
source $ad_hdl_dir/library/scripts/adi_ip_xilinx.tcl

# the mac and the stream fifos come from the corundum repository, see
# library/corundum/Readme.md for the location and the tested commit

set corundum_eth_dir "$ad_hdl_dir/../corundum/fpga/lib/eth"

adi_ip_create axi_eth_mac_1g
adi_ip_files axi_eth_mac_1g [list \
  "$ad_hdl_dir/library/common/up_axi.v" \
  "$corundum_eth_dir/rtl/eth_mac_1g.v" \
  "$corundum_eth_dir/rtl/axis_gmii_rx.v" \
  "$corundum_eth_dir/rtl/axis_gmii_tx.v" \
  "$corundum_eth_dir/rtl/lfsr.v" \
  "$corundum_eth_dir/rtl/mac_ctrl_rx.v" \
  "$corundum_eth_dir/rtl/mac_ctrl_tx.v" \
  "$corundum_eth_dir/rtl/mac_pause_ctrl_rx.v" \
  "$corundum_eth_dir/rtl/mac_pause_ctrl_tx.v" \
  "$corundum_eth_dir/lib/axis/rtl/axis_adapter.v" \
  "$corundum_eth_dir/lib/axis/rtl/axis_async_fifo.v" \
  "$corundum_eth_dir/lib/axis/rtl/axis_async_fifo_adapter.v" \
  "axi_eth_mac_1g_fifo.v" \
  "axi_eth_mac_1g_mdio.v" \
  "axi_eth_mac_1g_constr.xdc" \
  "axi_eth_mac_1g.v" ]

adi_ip_properties axi_eth_mac_1g

set cc [ipx::current_core]
set_property display_name {AXI Ethernet MAC 1G} $cc
set_property description {Open source 1G ethernet MAC, axienet compatible} $cc
adi_add_bus "s_axis_txd" "slave" \
  "xilinx.com:interface:axis_rtl:1.0" \
  "xilinx.com:interface:axis:1.0" \
  [list {"s_axis_txd_tdata" "TDATA"} \
        {"s_axis_txd_tkeep" "TKEEP"} \
        {"s_axis_txd_tvalid" "TVALID"} \
        {"s_axis_txd_tready" "TREADY"} \
        {"s_axis_txd_tlast" "TLAST"} ]

adi_add_bus "m_axis_rxd" "master" \
  "xilinx.com:interface:axis_rtl:1.0" \
  "xilinx.com:interface:axis:1.0" \
  [list {"m_axis_rxd_tdata" "TDATA"} \
        {"m_axis_rxd_tkeep" "TKEEP"} \
        {"m_axis_rxd_tvalid" "TVALID"} \
        {"m_axis_rxd_tready" "TREADY"} \
        {"m_axis_rxd_tlast" "TLAST"} ]

ipx::associate_bus_interfaces -busif s_axis_txd -clock s_axi_aclk $cc
ipx::associate_bus_interfaces -busif m_axis_rxd -clock s_axi_aclk $cc

adi_add_bus "gmii" "master" \
  "xilinx.com:interface:gmii_rtl:1.0" \
  "xilinx.com:interface:gmii:1.0" \
  [list {"gmii_txd" "TXD"} \
        {"gmii_tx_en" "TX_EN"} \
        {"gmii_tx_er" "TX_ER"} \
        {"gmii_rxd" "RXD"} \
        {"gmii_rx_dv" "RX_DV"} \
        {"gmii_rx_er" "RX_ER"} ]

adi_add_bus "mdio" "master" \
  "xilinx.com:interface:mdio_rtl:1.0" \
  "xilinx.com:interface:mdio:1.0" \
  [list {"mdio_mdc" "MDC"} \
        {"mdio_mdio_i" "MDIO_I"} \
        {"mdio_mdio_o" "MDIO_O"} \
        {"mdio_mdio_t" "MDIO_T"} ]

ipx::infer_bus_interface gmii_clk xilinx.com:signal:clock_rtl:1.0 $cc
ipx::infer_bus_interface gmii_rst xilinx.com:signal:reset_rtl:1.0 $cc
ipx::infer_bus_interface pcs_reset xilinx.com:signal:reset_rtl:1.0 $cc
ipx::infer_bus_interface phy_rst_n xilinx.com:signal:reset_rtl:1.0 $cc
ipx::infer_bus_interface axi_txd_arstn xilinx.com:signal:reset_rtl:1.0 $cc
ipx::infer_bus_interface axi_rxd_arstn xilinx.com:signal:reset_rtl:1.0 $cc

set_property value ACTIVE_HIGH [ipx::add_bus_parameter POLARITY \
  [ipx::get_bus_interfaces gmii_rst -of_objects $cc]]
set_property value ACTIVE_HIGH [ipx::add_bus_parameter POLARITY \
  [ipx::get_bus_interfaces pcs_reset -of_objects $cc]]
set_property value ACTIVE_LOW [ipx::add_bus_parameter POLARITY \
  [ipx::get_bus_interfaces phy_rst_n -of_objects $cc]]

adi_add_auto_fpga_spec_params

ipx::create_xgui_files $cc
ipx::save_core $cc
