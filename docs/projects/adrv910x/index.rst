.. _adrv910x:

ADRV910X HDL Project
===============================================================================

This design allows controlling, receiving and transmitting sample streams
from/to an ADRV9001/ADRV9002 device. Unlike the :ref:`adrv9001` project, each
source-synchronous interface (SSI) has its own physical interface type, so
LVDS and CMOS interfaces can be mixed in the same design.

The design is built around the :ref:`axi_adrv9001` interface core, configured
with the per-interface ``RX1_CMOS_LVDS_N``, ``RX2_CMOS_LVDS_N`` and
``TX1_CMOS_LVDS_N`` parameters:

- RX1 - LVDS (wideband)
- RX2 - CMOS (narrowband)
- TX1 - LVDS or CMOS, selected by the ``CMOS_LVDS_N`` build parameter
- TX2 - disabled (``DISABLE_TX2_SSI``)

The core is built with ``COMMON_2R2T_SUPPORT`` set to 0, which forces the
common Rx12/Tx12 path into R1 mode. The RX1 and RX2 receive paths therefore
run independently, each with its own DMA, and the independent SSI clocks are
excluded from timing between each other.

Supported boards
-------------------------------------------------------------------------------

- :adi:`ADRV9002NP/W1/PCBZ <EVAL-ADRV9002>`
- :adi:`ADRV9002NP/W2/PCBZ <EVAL-ADRV9002>`

Supported devices
-------------------------------------------------------------------------------

- :adi:`ADRV9002`

Supported carriers
-------------------------------------------------------------------------------

.. list-table::
   :widths: 35 35 30
   :header-rows: 1

   * - Evaluation board
     - Carrier
     - FMC slot
   * - ADRV9002
     - :xilinx:`ZCU102`
     - FMC HPC0

Block design
-------------------------------------------------------------------------------

In the **receive** direction, each RX interface feeds a channel packer
(:ref:`util_cpack2`) and is written to the DDR memory through its own DMA
(RX1 and RX2).

In the **transmit** direction, the digital source is either the internal DDS or
the DDR memory through the TX1 DMA, via :ref:`util_upack2`.

Configuration parameters
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

The following build parameter is available (passed to ``make``):

- ``CMOS_LVDS_N`` - interface type of TX1

  - 0 - LVDS (also selects the RX1 SSI clock to drive TX1)
  - 1 - CMOS (default)

RX1 is always LVDS and RX2 is always CMOS.

.. shell::

   $cd hdl/projects/adrv910x/zcu102
   $make CMOS_LVDS_N=0

Clock scheme
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

The clocks are managed by the device and are software programmable. Please
refer to the device datasheet for the various clocks within the device.

CPU/Memory interconnects addresses
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

The addresses are dependent on the architecture of the FPGA, having an offset
added to the base address from HDL (see more at :ref:`architecture cpu-intercon-addr`).

==================== ============
Instance             ZynqMP
==================== ============
axi_adrv910x         0x84A0_0000
axi_adrv910x_rx1_dma 0x84A3_0000
axi_adrv910x_rx2_dma 0x84A4_0000
axi_adrv910x_tx1_dma 0x84A5_0000
==================== ============

Interrupts
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

==================== === ============
Instance name        HDL Linux ZynqMP
==================== === ============
axi_adrv910x_rx1_dma 13  109
axi_adrv910x_rx2_dma 12  108
axi_adrv910x_tx1_dma 9   105
==================== === ============

Building the HDL project
-------------------------------------------------------------------------------

The design is built upon ADI's generic HDL reference design framework.
The sources are available on the :git-hdl:`HDL repository </>`. To get the
source you must
`clone <https://git-scm.com/book/en/v2/Git-Basics-Getting-a-Git-Repository>`__
the HDL repository.

**Linux/Cygwin/WSL**

.. shell::

   $cd hdl/projects/adrv910x/zcu102
   $make

A more comprehensive build guide can be found in the :ref:`build_hdl` user guide.

Resources
-------------------------------------------------------------------------------

HDL related
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

- :git-hdl:`ADRV910X HDL project source code <projects/adrv910x>`

.. list-table::
   :widths: 30 35 35
   :header-rows: 1

   * - IP name
     - Source code link
     - Documentation link
   * - AXI_ADRV9001
     - :git-hdl:`library/axi_adrv9001`
     - :ref:`axi_adrv9001`
   * - AXI_DMAC
     - :git-hdl:`library/axi_dmac`
     - :ref:`axi_dmac`
   * - AXI_SYSID
     - :git-hdl:`library/axi_sysid`
     - :ref:`axi_sysid`
   * - SYSID_ROM
     - :git-hdl:`library/sysid_rom`
     - :ref:`axi_sysid`
   * - UTIL_CPACK2
     - :git-hdl:`library/util_pack/util_cpack2`
     - :ref:`util_cpack2`
   * - UTIL_UPACK2
     - :git-hdl:`library/util_pack/util_upack2`
     - :ref:`util_upack2`

.. include:: ../common/more_information.rst

.. include:: ../common/support.rst
