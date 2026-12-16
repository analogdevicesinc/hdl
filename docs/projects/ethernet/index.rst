.. _ethernet:

Corundum Ethernet HDL project
===============================================================================

Overview
-------------------------------------------------------------------------------

The Ethernet reference designs run the
`Corundum NIC <https://github.com/ucsdsysnet/corundum>`__ on Altera SoC FPGA
development kits, with one Ethernet port on the FPGA's Ethernet Hard IP and
two-step IEEE 1588 PTP. Corundum's DMA writes to the HPS memory and its
registers sit on an HPS-to-FPGA bridge; the ``mqnic`` Linux driver runs the
NIC.

Each design uses two library IPs:

- :ref:`corundum_core`, the Corundum core, packaged for Platform Designer with
  a ``BOARD`` parameter that selects the board's configuration;
- the MAC glue IP of the board (``ethernet_fm87``, ``ethernet_a5e``), which
  connects one Corundum port to the Ethernet Hard IP.

``library/corundum/scripts/corundum_<board>_qsys.tcl`` instantiates the Hard
IP, its PLLs, the two IPs and joins them.

Supported carriers
-------------------------------------------------------------------------------

.. list-table::
   :widths: 30 25 20 25
   :header-rows: 1

   * - Carrier
     - Ethernet Hard IP
     - Port
     - Line rates
   * - :intel:`FM87 <content/www/us/en/products/details/fpga/development-kits/agilex/si-agi027.html>`
       (DK-SI-AGI027FA, AGIB027R31B1E1V)
     - F-tile Ethernet (``eth_f``)
     - QSFP-DD 0
     - 10, 25, 40 and 100 GbE
   * - Agilex 5 E-Series 065B Premium Development Kit (A5ED065BB32AE6SR0)
     - GTS Ethernet
     - SFP2 (J15)
     - 10 GbE

FM87
-------------------------------------------------------------------------------

The MAC/PCS is the F-tile Ethernet Hard IP (10GE-1, 25GE-1, 40GE-4 or
100GE-4, PTP Advanced accuracy where PTP is on) on QSFP-DD 0, lane 0 (lanes
0-3 at 40G and 100G). Corundum's DMA masters the HPS F2H port.

CPU/Memory interconnects addresses
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

The H2F bridge is at ``0x8000_0000``.

.. list-table::
   :widths: 40 25 35
   :header-rows: 1

   * - Region
     - H2F offset
     - Size
   * - Corundum AXI-Lite
     - ``0x0100_0000``
     - 16 MiB
   * - ``eth_f`` ``reconfig_eth``
     - ``0x0200_0000``
     - 64 KiB
   * - ``eth_f`` ``reconfig_xcvr``
     - ``0x0240_0000``
     - 1 MiB per lane; lanes 1-3 at ``0x0250_0000``, ``0x0260_0000``,
       ``0x0270_0000`` (40G and 100G only)

The Corundum interrupt is ``f2h_irq0`` bit 12, GIC SPI 29.

Limitations
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

- **DMA is 32-bit.** The F2H port takes only the low 32 bits of Corundum's
  64-bit DMA addresses. The ``mqnic`` driver requests a 64-bit DMA mask, so a
  buffer at or above 4 GiB aliases into low memory without any error. DMA must
  stay inside the F2H 32-bit window: limit it with ``dma-ranges`` in the device
  tree, or boot with ``mem=2G``. Check ``/proc/iomem`` before the driver
  probes.
- **DMA width.** Corundum's DMA runs at 250 MHz, 128 bits wide at 10G/25G/40G
  (32 Gb/s raw, below the 40G line rate) and 512 bits wide at 100G. The HPS
  F2H port is 512 bits.
- **PTP calibration needs the build's rate and FEC.** The driver cannot read
  them from the hardware: ``adi,ftile-rate`` and ``adi,ftile-fec`` in the
  device tree must match the build, or PTP timestamps will be wrong.
- **Builds without PTP.** At 40G the F-tile Ethernet IP has no IEEE 1588
  support (UG 683023, Table 2), so 40G always builds without PTP; ETH_PTP=0
  does the same at 10/25/100G. Such a build has no PTP timestamping:
  ``ethtool -T`` shows no hardware timestamps, though the PTP hardware clock is
  still there.

Pins
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

From the kit schematic and the ``eth_f`` example design QSF template for this
kit ("Production 1 4x F-Tile" board).

.. list-table::
   :widths: 30 20 50
   :header-rows: 1

   * - Signal
     - FPGA pin
     - Notes
   * - QSFP-DD lane 0 TX P/N
     - T7 / U8
     - FGTR13C_TX_Q2_CH0P/N (tile 13C, quad 2, channel 0)
   * - QSFP-DD lane 0 RX P/N
     - M1 / N2
     - FGTR13C_RX_Q2_CH0P/N
   * - QSFP-DD refclk P/N
     - R14 / U14
     - ETH_REFCLK_156.25M_P/N, REFCLK_FGTR13C_Q2_RX_CH4P/N, F-tile refclk
       index 4; fixed 156.25 MHz from the on-board clock device
   * - ModSelL
     - CL24
     - bank 2D
   * - ResetL
     - CM23
     - bank 2D
   * - LPMode
     - CP23
     - bank 2D
   * - ModPrsL
     - CR24
     - bank 2D
   * - IntL
     - CL26
     - bank 2D
   * - SCL / SDA
     - DE52 / DD51
     - bank 2E

At 40G and 100G the four lanes are tile 13C, quad 2, channels 0-3. The
``eth_f`` lane order is reversed against the QSFP-DD lanes, as in the Intel
40GE-4 and 100GE-4 examples for this kit:

.. list-table::
   :widths: 25 25 25 25
   :header-rows: 1

   * - ``eth_f`` lane
     - QSFP-DD lane
     - TX P/N
     - RX P/N
   * - 0
     - 3
     - AC10 / AB11
     - AC4 / AB5
   * - 1
     - 2
     - Y7 / AA8
     - T1 / U2
   * - 2
     - 1
     - W10 / V11
     - W4 / V5
   * - 3
     - 0
     - T7 / U8
     - M1 / N2

All sideband pins use the 1.2 V I/O standard: banks 2C-2F are powered from
P1V2_IO, and every sideband signal, including I2C, passes through a MAX3378
translator (U39, U40) with 4.7 kOhm pull-ups on the FPGA side.

The I2C (type ``0xC110``) and XCVR GPIO (type ``0xC101``) register blocks are
at Corundum CSR offset ``0x1000``. The ``mqnic`` driver creates I2C adapters
only for the board IDs it lists, and ``0x11720087`` is not one of them, so
module EEPROM access (``ethtool -m``) is not available.

PTP routing adjustment
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

The F-tile PTP calibration, which the ``mqnic`` driver runs, needs the TX/RX
routing delays of the compiled design (UG 683023 4.4.10). They change on every
compile, so the build carries them: ``system_project.tcl`` runs Intel's
``eth_f_ptp_report_dl_path_delay.tcl`` after the fit, and
``library/corundum/scripts/corundum_fm87_ptp_adj.tcl`` writes the values, per
lane and in femtoseconds, into a ROM in ``ethernet_fm87`` (register block type
``0x0000C1A0``). The driver reads them from there; if the block is missing, it
warns and uses 0.

External delays (QSFP module and board trace) go in the device tree,
``adi,ftile-tx-ext-delay-ps`` and ``adi,ftile-rx-ext-delay-ps``, one value per
lane or one for all lanes. They default to 0.

``ethernet_fm87`` registers the ToD it feeds to ``eth_f``, so the IP's ToD lags
the PHC by one MAC clock period: 6.4 ns at 10G, 2.56 ns at 25G and 100G. TX and
RX timestamps carry the same offset, which shows up in the clock offset rather
than the path delay. To remove it, add the period to
``adi,ftile-tx-ext-delay-ps`` and subtract it from
``adi,ftile-rx-ext-delay-ps``.

A5E
-------------------------------------------------------------------------------

The MAC/PCS is the GTS Ethernet Hard IP at 10GE-1 (device Group B supports
10GE-1 only, GTS Ethernet Hard IP UG 817676, Table 9). Corundum's DMA goes
through the HPS F2SDRAM bridge.

Port and pins
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

SFP2 (J15) is on GTS bank 4A channel 3, the only SFP channel with the Ethernet
MAC on E-Series devices. The pins come from the kit's ``golden_top.qsf`` and
match the GTS example design template.

.. list-table::
   :widths: 35 30 35
   :header-rows: 1

   * - Signal
     - Pin
     - I/O standard
   * - ``sfp_rx_p`` / ``sfp_rx_n``
     - BJ1 / BJ3
     - high-speed differential
   * - ``sfp_tx_p`` / ``sfp_tx_n``
     - BG7 / BG10
     - high-speed differential
   * - ``sfp_refclk_p``
     - BC29 (REFCLK_GTSR4A_RX)
     - CML, 156.25 MHz
   * - ``sfp_mod_abs``
     - BK22
     - 3.3-V LVCMOS
   * - ``sfp_tx_fault``
     - BH19
     - 3.3-V LVCMOS
   * - ``sfp_rx_los``
     - BF16
     - 3.3-V LVCMOS
   * - ``sfp_rs0`` / ``sfp_rs1``
     - BF36 / BF29
     - 3.3-V LVCMOS, driven high
   * - ``sfp_tx_disable``
     - BF25
     - 3.3-V LVCMOS
   * - ``sfp_scl`` / ``sfp_sda``
     - BU118 / BR118
     - 3.3-V LVCMOS
   * - ``sfp_refclk_sel``
     - B39
     - 1.8-V LVCMOS, driven low

- The SFP refclk passes a Si53307 mux (U419) whose select is driven through an
  NMOS from B39: low selects the Si5332 ``SFP_REFCLK``, high the Si5518 QSFP1
  clock. B39 has no pull, so the design drives it low.
- The SFP2 I2C lines are the FPGA_GP_3V3 bus, shared with the board's clock
  devices and the MAX10.
- The MAX10 controls the SFP2 module power.

Clocking and registers
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

- MAC, ToD and Corundum's MAC side run on ``o_clk_tx_div`` (TX) and
  ``o_clk_rec_div`` (RX), 156.25 MHz, with the IP's asynchronous adapters; the
  system PLL runs at 322.265625 MHz. The MAC removes the RX FCS and takes frames
  up to 9214 bytes, as Corundum expects.
- Corundum's core, DMA and PTP clock is 187.5 MHz, from a fabric IOPLL on the
  100 MHz board clock (the HPS user clock is 500 MHz / N). 64 bits at
  187.5 MHz is 12 Gb/s, above the 10G line rate.
- Corundum DMA goes through the HPS F2SDRAM bridge: not cache-coherent,
  128 bits, 32-bit addresses (see the device tree below).
- Lightweight H2F windows: Corundum at ``0x01000000``, the GTS Ethernet
  registers (``reconfig_eth_slave``, used by the driver's PTP calibration) at
  ``0x02000000``. Interrupt 8.

Building the HDL project
-------------------------------------------------------------------------------

The design is built upon ADI's generic HDL reference design framework. To get
the source you must
`clone <https://git-scm.com/book/en/v2/Git-Basics-Getting-a-Git-Repository>`__
the :git-hdl:`HDL repository </>`.

The Corundum sources are expected in a checkout next to the HDL repository, at
commit ``37f2607``, with the fixes from ``library/corundum`` applied:

.. shell:: bash

   $git clone https://github.com/ucsdsysnet/corundum.git
   $cd corundum
   $git checkout 37f2607
   $git apply ../hdl/library/corundum/patch_dma_if_axi_rd_quartus.patch
   $git apply ../hdl/library/corundum/patch_ptp_td_leaf.patch
   $git apply ../hdl/library/corundum/patch_tx_scheduler_rr.patch

Then go to the ``hdl/projects/ethernet/$carrier`` location and run the make
command. Quartus Prime Pro 26.1.0 is required.

.. shell:: bash

   $cd hdl/projects/ethernet/fm87
   $make ETH_RATE=100

The parameters are not make dependencies: run ``make clean`` before building
another configuration in the same directory.

.. list-table::
   :widths: 15 15 70
   :header-rows: 1

   * - Parameter
     - Carriers
     - Values
   * - ETH_RATE
     - FM87
     - Line rate in Gb/s: ``10`` (default), ``25``, ``40`` or ``100``. Selects
       the ``eth_f`` variant (10GE-1, 25GE-1, 40GE-4 4x10.3125G NRZ, 100GE-4
       4x25G NRZ), the MAC datapath width (64 bits; 128 bits at 312.5 MHz at
       40G; 512 bits at 100G) and the Corundum FIFO/RAM sizes.
   * - ETH_FEC
     - FM87
     - ``0`` (none) or ``528`` (RS(528,514) FEC). Default ``0`` at 10G and 40G
       (neither has RS-FEC) and ``528`` at 25G/100G, as 25GBASE-SR/CR and
       100GBASE-SR4/CR4 expect. It must match the link partner.
   * - ETH_PTP
     - FM87, A5E
     - ``1`` (default; at 40G only ``0``) for two-step PTP, ``0`` for none.

Software considerations
-------------------------------------------------------------------------------

Boot files
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

The HPS boots first and U-Boot loads the FPGA core, so the ``.sof`` is split
into a QSPI image and a core ``.rbf`` with the U-Boot SPL of the board's boot
stack (FM87 shown; for the A5E use ``ethernet_a5e`` and
``flash_loader=A5ED065BB32AE6SR0``):

.. shell:: bash

   $quartus_pfg -c ethernet_fm87.sof ethernet_fm87.jic \
   $  -o hps_path=u-boot-spl-dtb.hex -o device=MT25QU02G \
   $  -o flash_loader=AGIB027R31B1E1V -o mode=ASX4 -o hps=1

Program the ``.hps.jic`` into the QSPI flash once and load the ``.core.rbf``
from U-Boot before Linux:

.. code-block::

   bridge disable
   load mmc 0:1 0x10000000 ethernet_fm87.core.rbf
   fpga load 0 0x10000000 ${filesize}
   bridge enable

Programming the ``.sof`` over JTAG does not work with an HPS-first core.

Device tree, FM87
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

At 10G:

.. code-block::

   mqnic0: ethernet@81000000 {
           compatible = "corundum,mqnic";
           reg = <0x0 0x81000000 0x0 0x1000000>,
                 <0x0 0x82000000 0x0 0x10000>;
           reg-names = "csr", "ftile-eth";
           interrupt-parent = <&intc>;
           interrupts = <GIC_SPI 29 IRQ_TYPE_EDGE_RISING>;
           adi,ftile-rate = <10>;
           adi,ftile-fec = <0>;
   };

At 25G and 100G with RS-FEC, add the transceiver region (1 MiB per lane;
``0x100000`` at 25G) and set the rate:

.. code-block::

           reg = <0x0 0x81000000 0x0 0x1000000>,
                 <0x0 0x82000000 0x0 0x10000>,
                 <0x0 0x82400000 0x0 0x400000>;
           reg-names = "csr", "ftile-eth", "ftile-xcvr";
           adi,ftile-rate = <100>;
           adi,ftile-fec = <528>;

- Without PTP (40G, or ETH_PTP=0) only the ``csr`` region is given.
- ``adi,ftile-rate`` and ``adi,ftile-fec`` are the build's ETH_RATE and
  ETH_FEC. When they are absent the driver assumes 10 and 0, but a default 25G
  or 100G build has ETH_FEC 528: set both explicitly for those builds.
- No ``dma-coherent``: the F2H cache coherency translator issues AxCACHE 2
  (non-cacheable).

Device tree, A5E
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

On the ADI Agilex 5 device tree (``socfpga_agilex5_socdk.dtsi``, lightweight
bridge ``sys_hps_bridges`` at ``0x20000000``):

.. code-block::

   &sys_hps_bridges {
           /* F2SDRAM carries 32-bit addresses; the driver asks for a 64-bit mask */
           dma-ranges = <0x0 0x0 0xffffffff>;

           ethernet@1000000 {
                   compatible = "corundum,mqnic";
                   reg = <0x01000000 0x1000000>,
                         <0x02000000 0x100000>;
                   reg-names = "csr", "gts-eth";
                   interrupt-parent = <&intc>;
                   interrupts = <0 25 IRQ_TYPE_EDGE_RISING>;
                   adi,gts-tx-ext-delay-ps = <0>;
                   adi,gts-rx-ext-delay-ps = <0>;
           };
   };

- ``gts-eth`` makes the driver run the GTS PTP calibration; without PTP
  (ETH_PTP=0) only the ``csr`` region is given.
- FPGA-to-HPS interrupt 8 is GIC SPI 25 (17 + n).
- No ``dma-coherent``: the F2SDRAM path does not snoop the caches. The
  ``mqnic`` driver then reads each ring's last descriptor back before ringing
  its doorbell, so Corundum never fetches a descriptor still in flight to DDR.
- Without the ``dma-ranges`` (or with Linux memory above 4 GiB), a buffer in
  the upper DDR region is truncated and the NIC writes to the wrong memory.
- The ext-delay properties take the SFP module and board delays once measured.

Bring-up
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

#. **Check DMA reach before loading the driver.** Every ``System RAM`` range
   must end below ``0x1_0000_0000``, unless ``dma-ranges`` limits the device:

   .. shell:: bash

      $grep "System RAM" /proc/iomem

#. **Load the driver** and check ``dmesg``. With PTP, the driver reports the
   Hard IP calibration, for example on the FM87 at 10G:

   .. code-block::

      F-tile PTP: 10G no FEC, 1 lane
      F-tile PTP: routing adjust TX <fs> fs, RX <fs> fs; external delay TX 0 ps, RX 0 ps
      F-tile TX PTP calibrated
      F-tile RX PTP calibrated

   On the A5E the lines start with ``GTS``. RX calibrates once the link is up.
   The driver checks the Hard IP's PTP ready every 200 ms and redoes the TX
   flow after a TX reset and the RX flow after an RX reset or a link loss;
   while the link is down it waits silently.

#. **PTP.** ``ethtool -T <if>`` lists hardware TX/RX timestamping and a PHC
   index. Run ``ptp4l -i <if> -2 -H -s -m`` against a PTP master on the link,
   or ``--masterOnly=1`` with the link partner as slave.

Testing
-------------------------------------------------------------------------------

- FM87: tested at all four rates (link, traffic), and with ``ptp4l`` in both
  roles at 10/25/100G, with the driver's F-tile PTP calibration.
- A5E: the GTS Hard IP with ``ethernet_a5e`` passes a loopback simulation (16
  frames of 60-9000 bytes, TX and RX PTP calibration, constant RX-TX timestamp
  offset). On the kit, against a 10GBASE-T NIC through an SFP+ to RJ45 module:
  UDP and TCP in both directions and 60 s bidirectional runs without loss or
  stalls, with and without PTP; with PTP, the driver's GTS calibration and
  ``ptp4l`` in both roles.

Resources
-------------------------------------------------------------------------------

HDL related
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

- :git-hdl:`ETHERNET HDL project source code <projects/ethernet>`

.. list-table::
   :widths: 30 35 35
   :header-rows: 1

   * - IP name
     - Source code link
     - Documentation link
   * - CORUNDUM_CORE
     - :git-hdl:`library/corundum/corundum_core`
     - :ref:`corundum_core`
   * - ETHERNET_FM87
     - :git-hdl:`library/corundum/ethernet/fm87`
     - ---
   * - ETHERNET_A5E
     - :git-hdl:`library/corundum/ethernet/a5e`
     - ---

- `Corundum NIC <https://github.com/ucsdsysnet/corundum>`__

Software related
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

- :git-linux:`mqnic Linux driver <drivers/net/mqnic>`
- :git-linux:`corundum,mqnic device tree binding <Documentation/devicetree/bindings/net/corundum,mqnic.yaml>`

.. include:: ../common/more_information.rst

.. include:: ../common/support.rst
