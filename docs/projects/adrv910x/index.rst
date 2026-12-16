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

- ``P2_IF`` - interface to the device QSPIM port, which shares the ``dgpio``
  pins of the device (see :ref:`adrv910x p2-if`)

  - 0 - disabled, the ``dgpio`` pins are generic GPIOs (default)
  - 1 - SPI, using the PS SPI1 controller
  - 2 - QSPI, using a PL AXI Quad SPI controller

.. shell::

   $cd hdl/projects/adrv910x/zcu102
   $make CMOS_LVDS_N=0 P2_IF=2

.. _adrv910x p2-if:

QSPIM interface (P2_IF)
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

The ``P2_IF`` build parameter connects the QSPIM port of the device to the
processing system or to the programmable logic. The two options share the same
``dgpio`` pins, so only one of them can be selected at a time.

.. note::

   Use ``P2_IF=2`` for software that may drive the QSPIM port with one or four
   lanes. IO0 and IO1 are on the same pins (``dgpio_0`` and ``dgpio_1``) as the
   SPI MOSI and MISO signals of ``P2_IF=1``, so the same controller, driver and
   device-tree node cover both cases, and only the bus-width properties of the
   slave node change.

   Use ``P2_IF=1`` when no PL controller is wanted. In ``P2_IF=2`` the
   ``axi_quad_spi`` serial clock is the system clock divided by ``C_SCK_RATIO``,
   which is set to 8 in this design (100 MHz / 8 = 12.5 MHz on ZCU102). This is
   a build-time choice and not a limit of the IP; changing it requires checking
   the timing and the maximum rate supported by the device.

``P2_IF=1`` - SPI through the PS SPI1 controller (EMIO). No PL controller,
address range or interrupt is added.

==================== ======== ========================= =================
Signal               Pin      Device QSPIM direction    FPGA direction
==================== ======== ========================= =================
MOSI                 dgpio_0  Input                     Output (PS SPI1)
MISO                 dgpio_1  Output                    Input (PS SPI1)
CS                   dgpio_12 Input                     Output (PS SPI1)
SCLK                 dgpio_13 Input                     Output (PS SPI1)
==================== ======== ========================= =================

``P2_IF=2`` - Quad SPI through a PL ``axi_quad_spi`` instance
(``axi_quad_spi_ps2``), configured in quad mode with one chip select and a
``C_SCK_RATIO`` of 8, clocked from the system clock (100 MHz on ZCU102).

==================== ======== ==========================================
Signal               Pin      Direction
==================== ======== ==========================================
MSDIO0               dgpio_0  Bidirectional, controlled by ``io0_t``
MSDIO1               dgpio_1  Bidirectional, controlled by ``io1_t``
MSDIO2               dgpio_2  Bidirectional, controlled by ``io2_t``
MSDIO3               dgpio_3  Bidirectional, controlled by ``io3_t``
MCS0                 dgpio_12 Output, always driven by the FPGA
MCLK                 dgpio_13 Output, always driven by the FPGA
==================== ======== ==========================================

The pins used by the selected interface are not available as software GPIOs.

==================== =============== ============ ==============
Pin                  EMIO GPIO (HDL) Linux ZynqMP Reserved by
==================== =============== ============ ==============
dgpio_0              32              110          P2_IF = 1, 2
dgpio_1              33              111          P2_IF = 1, 2
dgpio_2              34              112          P2_IF = 2
dgpio_3              35              113          P2_IF = 2
dgpio_12             44              122          P2_IF = 1, 2
dgpio_13             45              123          P2_IF = 1, 2
==================== =============== ============ ==============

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
axi_quad_spi_ps2     0x84A6_0000
==================== ============

``axi_quad_spi_ps2`` is only present when ``P2_IF=2``.

Interrupts
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

==================== === ============
Instance name        HDL Linux ZynqMP
==================== === ============
axi_adrv910x_rx1_dma 13  109
axi_adrv910x_rx2_dma 12  108
axi_adrv910x_tx1_dma 9   105
axi_quad_spi_ps2     8   104
==================== === ============

``axi_quad_spi_ps2`` is only present when ``P2_IF=2``.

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
   * - AXI_QUAD_SPI (``P2_IF=2``)
     - Xilinx IP (no source in this repository)
     - Xilinx PG153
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
