.. _ad9166_ebz:

AD9166-FMC-EBZ HDL project
================================================================================

The :adi:`AD9166` is a high performance, wideband, on-chip vector signal
generator composed of a high speed JESD204B serializer/deserializer (SERDES)
interface, a flexible 16-bit digital datapath, an in-phase/quadrature (I/Q)
digital-to-analog converter (DAC) core, and an integrated differential to
single-ended output buffer amplifier, matched to a 50 Ω load.

The DAC core is based on a quad-switch architecture, which is configurable to
increase the effective DAC core update rate of up to 12.8 GSPS from a 6.4 GHz
DAC sampling clock, with an analog output bandwidth of DC to 9 GHz. The
digital datapath includes multiple interpolation filter stages and a
numerically controlled oscillator (NCO). The data interface consists of up to
eight JESD204B SERDES lanes, each capable of carrying up to 12.5 Gbps. A serial
peripheral interface (SPI) configures the DAC and the output amplifier and
monitors their status.

The :adi:`AD9166-FMC-EBZ <EVAL-AD9166>` evaluation board connects the
:adi:`AD9166` to an FPGA carrier through an FMC connector. The board includes
the clocking: a 122.88 MHz VCXO, the :adi:`ADF4372` PLL that generates the DAC
clock and the :adi:`HMC7044` clock distribution chip that generates the
JESD204B reference clock and the SYSREF signals.

This reference design streams samples from the system memory, or from the
internal DDS of the transport layer, over a JESD204B link to the
:adi:`AD9166`.

Supported boards
-------------------------------------------------------------------------------

- :adi:`AD9166-FMC-EBZ <EVAL-AD9166>`

Supported devices
-------------------------------------------------------------------------------

- :adi:`AD9166`
- :adi:`ADF4372`
- :adi:`HMC7044`

Supported carriers
-------------------------------------------------------------------------------

.. list-table::
   :widths: 35 35 30
   :header-rows: 1

   * - Evaluation board
     - Carrier
     - FMC slot
   * - :adi:`AD9166-FMC-EBZ <EVAL-AD9166>`
     - :xilinx:`ZCU102`
     - FMC HPC0

Block design
-------------------------------------------------------------------------------

Block diagram
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

The data path and clock domains are depicted in the below diagram:

.. image:: ad9166_ebz_zcu102_block_diagram.svg
   :width: 1000
   :align: center
   :alt: AD9166-FMC-EBZ/ZCU102 block diagram

.. important::

   This configuration was built using the ``make`` command with the default
   parameters (JESD204B mode 08, 12.5 Gbps lane rate):

   .. shell:: bash

      /hdl/projects/ad9166_ebz/zcu102
      $make

.. collapsible:: Click here for details on the block diagram modules

   .. list-table::
      :widths: 10 20 35 35
      :header-rows: 1

      * - Block name
        - IP name
        - Documentation
        - Additional info
      * - AXI_ADXCVR
        - :git-hdl:`axi_adxcvr <library/xilinx/axi_adxcvr>`
        - :ref:`axi_adxcvr amd`
        - dac_jesd204_xcvr
      * - AXI_DMAC
        - :git-hdl:`axi_dmac <library/axi_dmac>`
        - :ref:`axi_dmac`
        - dac_dma
      * - AXI_QUAD_SPI
        - AMD AXI Quad SPI
        - ---
        - axi_spi_fmc, the SPI of the FMC board
      * - DATA_OFFLOAD
        - :git-hdl:`data_offload <library/data_offload>`
        - :ref:`data_offload`
        - dac_data_offload, BRAM based
      * - TX JESD LINK
        - dac_jesd204_link
        - :ref:`axi_jesd204_tx`
        - Instantiated by ``adi_axi_jesd204_tx_create`` procedure
      * - TX JESD TPL
        - dac_jesd204_transport
        - :ref:`ad_ip_jesd204_tpl_dac`
        - Instantiated by ``adi_tpl_jesd204_tx_create`` procedure
      * - UTIL_ADXCVR
        - :git-hdl:`util_adxcvr <library/xilinx/util_adxcvr>`
        - :ref:`util_adxcvr`
        - util_dac_jesd204_xcvr
      * - UTIL_UPACK
        - :git-hdl:`util_upack2 <library/util_pack/util_upack2>`
        - :ref:`util_upack2`
        - dac_upack

The JESD204B transmit chain (transceiver, link layer, transport layer, upack,
DMA and data offload) is shared with the :ref:`dac_fmc_ebz` and
:ref:`ad916x_fmc` projects and comes from
:git-hdl:`projects/dac_fmc_ebz/common/dac_fmc_ebz_bd.tcl`. The AD9166 specific
part (SPI and lane polarity) is in
:git-hdl:`projects/ad9166_ebz/common/ad9166_ebz_bd.tcl`.

Clock scheme
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

All the clocks are generated on the :adi:`AD9166-FMC-EBZ <EVAL-AD9166>` from a
single VCO, so the DAC clock, the FPGA reference clock and SYSREF are phase
related:

- The 122.88 MHz VCXO is the reference of the :adi:`ADF4372`, which runs its
  VCO at 5 GHz.
- The ADF4372 RFAUX8 output (5 GHz) is the DAC clock.
- The ADF4372 RF8 output (2.5 GHz) drives the FIN input of the
  :adi:`HMC7044`. In this mode the HMC7044 PLL1 and PLL2 are not used and the
  chip only divides and distributes the clock:

  - channel 12: 2.5 GHz / 8 = 312.5 MHz, the GTH reference clock
    (FMC GBTCLK0_M2C) and the link clock (lane rate / 40)
  - channel 13: 2.5 GHz / 256 = 9.765625 MHz, the FPGA SYSREF (FMC LA00_CC)
  - channel 3: 2.5 GHz / 256 = 9.765625 MHz, the DAC SYSREF

The clocks that go to the FPGA are shown below:

.. image:: ad9166_ebz_clock_scheme_zcu102.svg
   :width: 1000
   :align: center
   :alt: AD9166-FMC-EBZ/ZCU102 clock scheme

| DAC clock - 5 GHz
| Data rate (fDAC / 2x interpolation) - 2.5 GSPS
| REFCLK - 312.5 MHz (lane rate / 40)
| Link clock - 312.5 MHz
| LMFC - 39.0625 MHz
| SYSREF - 9.765625 MHz (LMFC / 4)
| JESD204B lane rate - 12.5 Gbps

.. note::

   The HMC7044 PLLs are not used in the FIN mode, so the HMC7044 lock status
   bits (and the DS4 LED driven by the HMC7044 GPIO2) report "unlocked". This is
   expected. The VCXO is free running, so the absolute frequency accuracy of the
   output follows the VCXO tolerance.

Configuration modes
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

The configuration parameters that can be set along with the **make** command
are:

- **ADI_DAC_MODE**: the JESD204B mode of the AD9166, which sets the M, L, S,
  F, HD, N and NP parameters (see
  :git-hdl:`projects/ad9166_ebz/common/config.tcl`)

  - **08 (default)**: L=8, M=2, S=2, F=1, NP=16

- **ADI_LANE_RATE**: the lane rate, in Gbps

  - **12.5 (default)**: only 12.5 Gbps is supported, the transceiver settings
    and the 312.5 MHz reference clock constraint are fixed for this rate

- M, L, S, NP: override the JESD204B parameters set by ADI_DAC_MODE

Other modes of the AD9166 (see the AD9166 data sheet, Table "JESD204B modes")
need a change of the HDL parameters, of the clock configuration and of the
Linux device tree.

Detailed description
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

The design has one JESD204B transmit chain with 8 lanes at a rate of
12.5 Gbps. The chain consists of a transport layer represented by a JESD TPL
module, a link layer represented by a JESD LINK module and a physical layer
represented by an XCVR module. The link operates in **subclass 1**.

The link operates in JESD204B mode 08 of the AD9166, with the following
parameters:

Framer parameters: L=8, M=2, F=1, S=2, K=32, N=16, NP=16

The AD9166 uses 2x interpolation (fDAC = 5 GHz, data rate = 2.5 GSPS). The
transport layer receives 256 bits per link clock cycle, which represents 8
samples per converter (I and Q).

The samples come from the system memory: the DMA writes the samples once into
the data offload (BRAM, 512 KiB), which then replays them cyclically at the
rate of the link. The DMA bandwidth from the system memory is lower than the
80 Gbps needed by the DAC, so the data offload must be used in cyclic mode.
The transport layer can also generate the samples with its internal DDS.

.. collapsible:: JESD204 Physical layer

   The 8 lanes use the GTH QPLL with the 312.5 MHz reference clock. The QPLL
   settings in :git-hdl:`projects/ad9166_ebz/zcu102/system_bd.tcl` and the
   reference clock constraint are fixed for the 12.5 Gbps lane rate.

   The FPGA lane *i* connects to the AD9166 SERDIN *i* (the lane order is set by
   the pin placement in
   :git-hdl:`projects/ad9166_ebz/zcu102/system_constr.xdc`). On the
   AD9166-FMC-EBZ the P and N signals of the lanes 4 to 7 are swapped, so the
   transceiver inverts these lanes (``TX_LANE_INVERT = 0xF0``).

   ============ ================== ================ ========
   FPGA TX lane FMC HPC0 pin       AD9166 input     Polarity
   ============ ================== ================ ========
   0            C2/C3 (DP0)        SERDIN0          normal
   1            A22/A23 (DP1)      SERDIN1          normal
   2            A26/A27 (DP2)      SERDIN2          normal
   3            A30/A31 (DP3)      SERDIN3          normal
   4            B32/B33 (DP7)      SERDIN4          inverted
   5            A34/A35 (DP4)      SERDIN5          inverted
   6            B36/B37 (DP6)      SERDIN6          inverted
   7            A38/A39 (DP5)      SERDIN7          inverted
   ============ ================== ================ ========

.. collapsible:: JESD204 Link layer

   The link layer receives SYSREF from the HMC7044 channel 13 (FMC LA00_CC) and
   SYNC~ from the AD9166 SYNCOUT± (FMC LA01_CC), both LVDS. SYSREF is not
   registered in the IOB (``SYSREF_IOB = false``).

.. collapsible:: JESD204 Transport layer

   The transport layer has 2 channels (I and Q, M=2) of 16 bits. Each channel
   can be sourced from the DMA, through the data offload and the upack, or from
   the internal DDS.

.. collapsible:: Top file

   The four SPI devices of the FMC board share the SCLK and SDIO lines, through
   the FXLA108 level translator. The HMC7044 and the ADF4372 support only
   3-wire SPI, so their reads come back on SDIO (FMC LA03_N). The AD9166 DAC
   and the AD9166 output amplifier are 3-wire after reset; their Linux drivers
   switch them to 4-wire SPI, so their reads come back on the AD9166 SDO pin
   (FMC_MISO, LA04_P). The top file selects SDO as the SPI MISO when the DAC
   (CS1) or the amplifier (CS4) chip select is active, and SDIO otherwise.

   The level translator is always enabled (FMC_SPI_EN = 0). The carrier must
   set VADJ to 1.8 V.

CPU/Memory interconnects addresses
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

The addresses are dependent on the architecture of the FPGA, having an offset
added to the base address from HDL (see more at :ref:`architecture cpu-intercon-addr`).

======================== ===========
Instance                 ZynqMP
======================== ===========
dac_jesd204_transport    0x84A0_4000
dac_jesd204_xcvr         0x84A6_0000
dac_jesd204_link         0x84A9_0000
axi_spi_fmc              0x8530_0000
dac_dma                  0x9C42_0000
dac_data_offload         0x9C43_0000
======================== ===========

SPI connections
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

.. list-table::
   :widths: 25 25 25 25
   :header-rows: 1

   * - SPI type
     - SPI manager instance
     - SPI subordinate
     - CS
   * - PL
     - axi_spi_fmc
     - AD9166 (DAC)
     - 0
   * - PL
     - axi_spi_fmc
     - HMC7044
     - 1
   * - PL
     - axi_spi_fmc
     - ADF4372
     - 2
   * - PL
     - axi_spi_fmc
     - AD9166 (amplifier)
     - 3

GPIOs
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

To know how the Software GPIO numbers are calculated, check out
:ref:`GPIOs - HDL Architecture page <architecture gpio>`.

===============  =========  =======  ===================
GPIO signal      Direction  HDL no.  Zynq UltraScale+ MP
===============  =========  =======  ===================
fmc_txen         INOUT      25       103
===============  =========  =======  ===================

.. admonition:: Legend
   :class: note

   - GPIO signal = name of the GPIO in the HDL project
   - Direction = from the FPGA point of view
   - HDL no. = HDL GPIO EMIO
   - Zynq UltraScale+ MP = Software GPIO (Linux GPIO number), to be used in
     device trees

``fmc_txen`` drives the AD9166 TX_ENABLE pin (FMC LA07_P).

Interrupts
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Below are the Programmable Logic interrupts used in this project.

================ === ============ =============
Instance name    HDL Linux ZynqMP Actual ZynqMP
================ === ============ =============
dac_dma          12  108          140
dac_jesd204_link 10  106          138
axi_spi_fmc      9   105          137
================ === ============ =============

Building the HDL project
-------------------------------------------------------------------------------

The design is built upon ADI's generic HDL reference design framework.
ADI distributes the bit/elf files of these projects as part of the
:dokuwiki:`ADI Kuiper Linux <resources/tools-software/linux-software/kuiper-linux>`.
If you want to build the sources, ADI makes them available on the
:git-hdl:`HDL repository </>`. To get the source you must
`clone <https://git-scm.com/book/en/v2/Git-Basics-Getting-a-Git-Repository>`__
the HDL repository.

Then go to the hdl/projects/ad9166_ebz/zcu102 location and run the make
command.

**Linux/Cygwin/WSL**

Example of running the ``make`` command without parameters (using the default
configuration):

.. shell:: bash

   $cd hdl/projects/ad9166_ebz/zcu102
   $make

Example of running the ``make`` command with parameters:

.. shell:: bash

   $cd hdl/projects/ad9166_ebz/zcu102
   $make ADI_DAC_MODE=08 ADI_LANE_RATE=12.5

A more comprehensive build guide can be found in the :ref:`build_hdl` user guide.

Software considerations
-------------------------------------------------------------------------------

- The lanes 4 to 7 are inverted in the FPGA transceiver, so the AD9166 lane
  inversion (register 0x334) and the lane crossbar (registers 0x308 to 0x30B)
  keep their default values.
- The AD9166 DAC and amplifier drivers must switch the devices to 4-wire SPI
  (DAC register 0x000, amplifier register 0x00) before the first read; the HDL
  expects their reads on SDO.
- The HMC7044 is configured in the device tree for the FIN mode (PLL1 and PLL2
  not used), with the output dividers listed in the clock scheme.

Resources
-------------------------------------------------------------------------------

Systems related
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

- `UG-1698, AD9166-FMC-EBZ Evaluation Board User Guide <https://www.analog.com/media/en/technical-documentation/user-guides/ad9166-fmc-ebz-ug-1698.pdf>`__

Hardware related
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

- Product datasheets:

  - :adi:`AD9166`
  - :adi:`ADF4372`
  - :adi:`HMC7044`

HDL related
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

- :git-hdl:`AD9166-FMC-EBZ HDL project source code <projects/ad9166_ebz>`

.. list-table::
   :widths: 30 35 35
   :header-rows: 1

   * - IP name
     - Source code link
     - Documentation link
   * - AXI_DMAC
     - :git-hdl:`library/axi_dmac`
     - :ref:`axi_dmac`
   * - AXI_SYSID
     - :git-hdl:`library/axi_sysid`
     - :ref:`axi_sysid`
   * - AXI_JESD204_TX
     - :git-hdl:`library/jesd204/axi_jesd204_tx`
     - :ref:`axi_jesd204_tx`
   * - AXI_ADXCVR for AMD
     - :git-hdl:`library/xilinx/axi_adxcvr`
     - :ref:`axi_adxcvr amd`
   * - DATA_OFFLOAD
     - :git-hdl:`library/data_offload`
     - :ref:`data_offload`
   * - UTIL_DO_RAM
     - :git-hdl:`library/util_do_ram`
     - :ref:`data_offload`
   * - JESD204_TPL_DAC
     - :git-hdl:`library/jesd204/ad_ip_jesd204_tpl_dac`
     - :ref:`ad_ip_jesd204_tpl_dac`
   * - SYSID_ROM
     - :git-hdl:`library/sysid_rom`
     - :ref:`axi_sysid`
   * - UTIL_ADXCVR for AMD
     - :git-hdl:`library/xilinx/util_adxcvr`
     - :ref:`util_adxcvr`
   * - UTIL_UPACK2
     - :git-hdl:`library/util_pack/util_upack2`
     - :ref:`util_upack2`

- :dokuwiki:`[Wiki] Generic JESD204B block designs <resources/fpga/docs/hdl/generic_jesd_bds>`
- :ref:`jesd204`

Software related
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Linux support:

- :git-linux:`AD9166 DAC Linux driver ad9162.c <drivers/iio/frequency/ad9162.c>`
- :git-linux:`AD9166 amplifier Linux driver ad916x_amp.c <drivers/iio/amplifiers/ad916x_amp.c>`
- :git-linux:`ADF4372 Linux driver adf4371.c <drivers/iio/frequency/adf4371.c>`
- :git-linux:`HMC7044 Linux driver hmc7044.c <drivers/iio/frequency/hmc7044.c>`
- :external+linux:doc:`AD916X DAC Linux Driver page <drivers/iio-pll/ad9162>`

.. collapsible:: Linux devicetrees:

  - :git-linux:`Linux device tree (MODE 08) adi-ad9166-fmc-ebz.dtsi <arch/arm64/boot/dts/xilinx/adi-ad9166-fmc-ebz.dtsi>`
  - :git-linux:`Linux device tree (MODE 08) zynqmp-zcu102-rev10-ad9166-fmc-ebz.dts <arch/arm64/boot/dts/xilinx/zynqmp-zcu102-rev10-ad9166-fmc-ebz.dts>`

.. include:: ../common/more_information.rst

.. include:: ../common/support.rst
