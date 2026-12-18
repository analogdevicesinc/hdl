.. _axi_eth_mac_1g:

AXI Ethernet MAC 1G
================================================================================

.. hdl-component-diagram::

The :git-hdl:`AXI Ethernet MAC 1G <library/axi_eth_mac_1g>` IP core is an open
source 10/100/1000 Mb/s Ethernet MAC with a GMII interface towards an external
PCS/PMA (for example the AMD 1G/2.5G Ethernet PCS/PMA or SGMII core) and
AXI4-Stream interfaces towards an AXI DMA.

It is a replacement for the MAC of the AMD AXI Ethernet Subsystem in designs
where the Tri-Mode Ethernet MAC license is not available. The register map is
the subset of the AXI Ethernet register map that the Linux ``xilinx_axienet``
driver uses when the core is described with ``xlnx,eth-hasnobuf``, so no new
driver is needed.

The MAC itself and the stream FIFOs are not part of this repository: they are
taken from the `Corundum NIC <https://github.com/corundum/corundum>`__
repository (``fpga/lib/eth``), which must be cloned next to the HDL repository,
at the commit used by :ref:`corundum`. That commit is not reachable from the
branches of the Corundum repository, so it has to be fetched by its full hash:

.. code-block:: bash

   hdl/../> git clone https://github.com/corundum/corundum.git
   hdl/../> cd corundum
   corundum/> git fetch origin 37f26075da8ad4361c196d2f43d6253b8470c6fa
   corundum/> git checkout FETCH_HEAD

The patch for the 10G Corundum Ethernet core is not needed by this IP core.

Features
--------------------------------------------------------------------------------

* 10/100/1000 Mb/s full duplex, GMII with clock enable (SGMII PCS/PMA)
* Frame FIFOs on both directions, frames with a bad FCS are dropped
* IEEE 802.3 clause 22 MDIO master, shared between the external PHY and the
  management interface of the PCS/PMA
* PHY reset generation
* No checksum offload, no address filtering, no statistics counters and no
  interrupt; the control and status streams of the AXI Ethernet Subsystem do
  not exist

Files
--------------------------------------------------------------------------------

.. list-table::
   :header-rows: 1

   * - Name
     - Description
   * - :git-hdl:`library/axi_eth_mac_1g/axi_eth_mac_1g.v`
     - Verilog source for the peripheral (register map, resets).
   * - :git-hdl:`library/axi_eth_mac_1g/axi_eth_mac_1g_fifo.v`
     - Verilog source for the MAC and the stream FIFOs instances.
   * - :git-hdl:`library/axi_eth_mac_1g/axi_eth_mac_1g_mdio.v`
     - Verilog source for the MDIO master.
   * - :git-hdl:`library/axi_eth_mac_1g/axi_eth_mac_1g_constr.xdc`
     - Timing constraints for the clock domain crossings.
   * - :git-hdl:`library/axi_eth_mac_1g/axi_eth_mac_1g_ip.tcl`
     - TCL script to generate the Vivado IP-integrator project.

Configuration Parameters
--------------------------------------------------------------------------------

.. hdl-parameters::

   * - ID
     - Core ID, not used.
   * - TX_FIFO_DEPTH
     - Depth of the transmit frame FIFO, in bytes.
   * - RX_FIFO_DEPTH
     - Depth of the receive frame FIFO, in bytes.
   * - PHY_RESET_WIDTH
     - Width of the counter that defines the length of the PHY reset pulse,
       2^(PHY_RESET_WIDTH-1) periods of ``s_axi_aclk``.
   * - PCS_RESET_RETRY_WIDTH
     - Width of the counter that defines how long the PCS/PMA may stay in
       reset (``gmii_rst`` asserted) before its reset is pulsed again,
       2^(PCS_RESET_RETRY_WIDTH-1) periods of ``s_axi_aclk``.

Interface
--------------------------------------------------------------------------------

.. hdl-interfaces::

   * - gmii_clk
     - GMII clock, 125 MHz, from the PCS/PMA.
   * - gmii_rst
     - Reset of the GMII clock domain, active high.
   * - gmii_clk_en
     - Clock enable for the 10 and 100 Mb/s rates, from the PCS/PMA.
   * - gmii
     - GMII interface to the PCS/PMA.
   * - speed_is_10_*
     - ``speed_is_10_100``, line rate selection for the PCS/PMA: 10 or
       100 Mb/s.
   * - speed_is_*
     - ``speed_is_100``, line rate selection for the PCS/PMA: 100 Mb/s.
   * - pcs_reset
     - Reset for the PCS/PMA, active high. It is asserted with the reset of
       the processor and with the resets of the DMA, and again while the
       PCS/PMA stays in reset (``gmii_rst`` asserted).
   * - mdio
     - MDIO bus of the external PHY.
   * - pcs_mdc
     - MDIO clock for the management interface of the PCS/PMA.
   * - pcs_mdio_i
     - MDIO data to the management interface of the PCS/PMA.
   * - pcs_mdio_o
     - MDIO data from the management interface of the PCS/PMA.
   * - pcs_mdio_t
     - MDIO tristate from the management interface of the PCS/PMA.
   * - phy_rst_n
     - Reset for the external PHY, active low. It is asserted only with the
       reset of the processor.
   * - axi_txd_arstn
     - Reset from the transmit channel of the DMA, active low.
   * - axi_rxd_arstn
     - Reset from the receive channel of the DMA, active low.
   * - s_axis_txd
     - Frames to transmit, without FCS, from the DMA.
   * - m_axis_rxd
     - Received frames, without FCS, to the DMA.
   * - s_axi
     - AXI Slave Memory Map interface.

Register Map
--------------------------------------------------------------------------------

The addresses and the bit fields are the ones of the AXI Ethernet Subsystem.
A register that is not listed reads as zero and ignores writes.

.. list-table::
   :header-rows: 1
   :widths: 10 10 80

   * - Address
     - Name
     - Description
   * - 0x014
     - IE
     - Interrupt enable, storage only.
   * - 0x400
     - RCW0
     - Receive configuration word 0, storage only.
   * - 0x404
     - RCW1
     - Receive configuration word 1. Bit 28 enables the receiver (default 1),
       the other bits are storage only.
   * - 0x408
     - TC
     - Transmit configuration. Bit 28 enables the transmitter (default 1), the
       other bits are storage only.
   * - 0x40c
     - FCC
     - Flow control configuration, storage only.
   * - 0x410
     - EMMC
     - Bits [31:30] select the line rate: 0 for 10 Mb/s, 1 for 100 Mb/s and
       2 for 1000 Mb/s (default). Bits [29:28] read as 1.
   * - 0x500
     - MDIO_MC
     - MDIO setup. Bit 6 is the MDIO enable and bits [5:0] the clock divider,
       the MDC frequency is ``s_axi_aclk`` / (2 * (divider + 1)).
   * - 0x504
     - MDIO_MCR
     - MDIO control. Bits [28:24] are the PHY address, bits [20:16] the
       register address, bits [15:14] the operation (1 write, 2 read), bit 11
       starts the transfer and bit 7 reads as 1 when the master is ready.
   * - 0x508
     - MDIO_MWD
     - MDIO write data, bits [15:0].
   * - 0x50c
     - MDIO_MRD
     - MDIO read data, bits [15:0]. Bit 16 reads as 1 when the master is ready.
   * - 0x700
     - UAW0
     - Unicast address word 0, storage only.
   * - 0x704
     - UAW1
     - Unicast address word 1, storage only.
   * - 0x708
     - FMC
     - Frame filter control, storage only.
   * - 0x710
     - AF0
     - Address filter 0, storage only.
   * - 0x714
     - AF1
     - Address filter 1, storage only.

Design Guidelines
--------------------------------------------------------------------------------

The core is meant to be connected like the MAC inside the AXI Ethernet
Subsystem:

* the ``gmii`` interface, ``gmii_clk``, ``gmii_rst``, ``gmii_clk_en`` and the
  ``speed_is_*`` outputs to a PCS/PMA core with the SGMII standard and the
  MDIO management interface enabled, at a PHY address that is different from
  the one of the external PHY;
* ``s_axis_txd`` and ``m_axis_rxd`` to an AXI DMA with scatter gather enabled
  and without the control and status streams
  (``c_sg_include_stscntrl_strm`` = 0);
* ``s_axi_aclk`` is also the clock of the two streams.

With an LVDS (asynchronous oversampling) PCS/PMA, the reference clock may come
from the PHY, which drives it only once it is configured: on VCU118 the Linux
driver of the DP83867 enables it when the interface is opened, after the DMA
reset that releases the PCS/PMA. The PCS/PMA then stays in reset, so the core
pulses ``pcs_reset`` again every 2^(PCS_RESET_RETRY_WIDTH-1) periods of
``s_axi_aclk`` while ``gmii_rst`` is asserted.

An example is the ``open_eth_mac`` option of the VCU118 base design,
:git-hdl:`projects/common/vcu118/vcu118_system_bd.tcl`.

Software Support
--------------------------------------------------------------------------------

The Linux ``xilinx_axienet`` driver is used. In the device tree, the node of
the AXI Ethernet Subsystem must be changed to describe a core without internal
buffers and without checksum offload, with a 64 KiB register window:

.. code-block:: dts

   &axi_ethernet {
   	reg = <0x40c00000 0x10000>;
   	xlnx,eth-hasnobuf;
   	xlnx,txcsum = <0x0>;
   	xlnx,rxcsum = <0x0>;
   };

References
--------------------------------------------------------------------------------

* HDL IP core at :git-hdl:`library/axi_eth_mac_1g`
* :ref:`corundum`
