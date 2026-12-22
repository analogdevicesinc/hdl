.. _axi_hsci:

AXI HSCI
================================================================================

.. hdl-component-diagram::

The :git-hdl:`AXI HSCI <library/axi_hsci>` core implements the controller for
the High Speed Serial Control Interface (HSCI), a faster alternative to SPI
on devices such as :adi:`AD9084` and :adi:`AD9088`. It has a 32-bit AXI4-Lite
slave interface and an 8-bit parallel PHY interface. The serial link uses four
LVDS pairs (one clock and one data pair in each direction) at up to 1.6 Gbit/s
per direction with an 800 MHz forwarded DDR clock.

Features
--------------------------------------------------------------------------------

* 32K x 32-bit dual-port transfer buffer
* Read, write and read-modify-write transactions
* 1 to 4 address bytes
* Manual and automatic link-up
* MOSI PN15 generator and MISO PN15 checker

Files
--------------------------------------------------------------------------------

.. list-table::
   :header-rows: 1

   * - Name
     - Description
   * - :git-hdl:`library/axi_hsci/axi_hsci.sv`
     - Top module.
   * - :git-hdl:`library/axi_hsci/hsci_master_top.sv`
     - Register map, transfer buffer and HSCI core.
   * - :git-hdl:`library/axi_hsci/hsci_master_axi_slave.sv`
     - AXI-Lite address decoder.
   * - :git-hdl:`library/axi_hsci/hsci_master_regs_regs.sv`
     - Register map.
   * - :git-hdl:`library/axi_hsci/hsci_mcore.v`
     - Encoder, decoder, frame detector and link-up controller.
   * - :git-hdl:`library/axi_hsci/axi_hsci_ip.tcl`
     - Vivado IP packaging script.

Configuration Parameters
--------------------------------------------------------------------------------

.. hdl-parameters::

   * - AXI_ADDR_WIDTH
     - Transfer buffer address width.
   * - AXI_DATA_WIDTH
     - AXI data width.
   * - REGMAP_ADDR_WIDTH
     - Register DWORD address width.
   * - S_AXI_ADDR_WIDTH
     - AXI byte address width.

Keep the default parameter values; the internal AXI interface and buffer
widths are fixed.

Interface
--------------------------------------------------------------------------------

.. hdl-interfaces::

   * - s_axi_aclk
     - AXI clock.
   * - s_axi_aresetn
     - AXI reset, active low.
   * - s_axi
     - AXI-Lite slave interface.
   * - hsci_pclk
     - Parallel clock from the PHY.
   * - hsci_menc_clk
     - MOSI clock pattern to the PHY.
   * - hsci_mosi_data
     - MOSI data to the PHY.
   * - hsci_miso_data
     - MISO data from the PHY.
   * - hsci_pll_reset
     - PHY reset, driven by ``HSCI_PLL_RESET``.
   * - hsci_rst_seq_done
     - PHY reset sequence done.
   * - hsci_pll_locked
     - PHY PLL locked.
   * - hsci_vtc_rdy_bsc_tx
     - PHY TX VTC ready.
   * - hsci_dly_rdy_bsc_tx
     - PHY TX delay ready.
   * - hsci_vtc_rdy_bsc_rx
     - PHY RX VTC ready.
   * - hsci_dly_rdy_bsc_rx
     - PHY RX delay ready.

Operation
--------------------------------------------------------------------------------

The PHY is external to the core. In :ref:`ad9084_ebz`, it uses the
:git-hdl:`High Speed SelectIO Wizard <projects/ad9084_ebz/common/hsci_phy_top.sv>`
on VCU118 (UltraScale+) and the
:git-hdl:`Advanced IO Wizard <projects/ad9084_ebz/common/versal_hsci_phy.tcl>`
on Versal.

The register map and buffer port A use ``s_axi_aclk``. The HSCI logic and
buffer port B use ``hsci_pclk``. Software must set ``HSCI_MASTER_RSTN`` to
release the HSCI logic from reset; the logic remains in reset while
``hsci_pll_locked`` is low. ``HSCI_PLL_RESET`` controls the external PHY
reset separately.

Configure the device for link-up over SPI as described in UG-2300. For
automatic link-up, set ``HSCI_AUTO_LINKUP`` and poll ``LINK_ACTIVE`` in
``HSCI_MASTER_LINKUP_STATUS``. ``HSCI_MASTER_LINKUP_STATUS2`` reports the
training results and FSM state; ``HSCI_MASTER_LINK_ERR_INFO`` captures link-up
failures. Reset the HSCI master logic before retrying automatic link-up.
For manual link-up, ``HSCI_MAN_LINKUP`` sends the sub-frame programmed in
``HSCI_MAN_LINKUP_WORD``; ``LINK_ACTIVE`` does not report manual link-up.
Clear the link-up enable bits before issuing transfers so that the encoder
can return to idle.

To start a transfer:

#. Wait for ``MASTER_DONE`` before modifying the request buffer.
#. Store the slave address in its own 32-bit word, with the first address byte
   in bits [7:0]. For a write or read-modify-write, pack the payload into the
   following words, starting at bits [7:0] of each word. Start each subsequent
   transaction in the sequence with an address at the next word boundary.
#. Set ``HSCI_BRAM_START_ADDRESS`` to the DWORD offset of the first address word.
#. Set the transaction count, address size, byte count, command and transfer
   size. For read-modify-write, place the mask bytes before the data bytes for
   each transfer unit (byte, half-word or word). ``HSCI_BYTE_NUM`` counts both
   the mask and data bytes.
#. Write 1 to ``HSCI_RUN``. Allow the trigger to cross into the ``hsci_pclk``
   domain before polling ``MASTER_DONE`` with a timeout. ``MASTER_DONE``
   indicates encoder idle, not that the transaction succeeded.

Read responses start at ``BRAM_0`` (DWORD offset 0x0001), with the first byte
in bits [7:0]. Place the read request words outside the response area.

Register Map
--------------------------------------------------------------------------------

The AXI address range is 256 KiB. The table's HDL column gives DWORD offsets;
the column labeled DWORD gives the corresponding AXI byte offsets. Use
aligned 32-bit writes: the core does not use AXI write strobes.

.. hdl-regmap::
   :name: axi_hsci

Software Support
--------------------------------------------------------------------------------

* :git-linux:`Linux controller driver <main:drivers/misc/adi-axi-hsci.c>`
* :git-linux:`Linux AD9084/AD9088 device driver <main:drivers/iio/trx-rf/ad9088/ad9088.c>`

References
--------------------------------------------------------------------------------

* HDL source: :git-hdl:`library/axi_hsci`
* Reference project: :ref:`ad9084_ebz`
* :adi:`UG-2300, AD9084/AD9088 Device User Guide <media/en/technical-documentation/user-guides/ad9084-ad9088-ug.pdf>`
