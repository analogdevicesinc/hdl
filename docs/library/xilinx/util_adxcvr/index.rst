.. _util_adxcvr:

UTIL_ADXCVR core for AMD Xilinx devices
================================================================================

.. hdl-component-diagram::
   :path: library/xilinx/util_adxcvr

The
:git-hdl:`util_adxcvr <library/xilinx/util_adxcvr>`
IP core instantiates a Gigabit Transceiver (GT) and sets up the required
configuration. Basically, it is a simple wrapper file for a GT\* Column,
exposing just the necessary ports and attributes.

.. note::
    To understand the below wiki page is important to have a basic
    understanding about High Speed Serial I/O interfaces and Gigabit Serial
    Transceivers. To find more information about these technologies, please visit
    the :xilinx:`AMD Xilinx's solution center <support/answers/37181.html>`.

Currently this IP supports three different GT types:

-  GTXE2
   (:xilinx:`7 Series devices <support/documentation/user_guides/ug476_7Series_Transceivers.pdf>`)
-  GTHE3
   (:xilinx:`Ultrascale and Ultrascale+ <support/documentation/user_guides/ug576-ultrascale-gth-transceivers.pdf>`)
-  GTHE4
   (:xilinx:`Ultrascale and Ultrascale+ <support/documentation/user_guides/ug576-ultrascale-gth-transceivers.pdf>`)
-  GTYE4
   (:xilinx:`Ultrascale and Ultrascale+ <support/documentation/user_guides/ug578-ultrascale-gty-transceivers.pdf>`)

Features
--------------------------------------------------------------------------------

*  Supports GTX2, GTH3 and GTH4
*  Exposes all the necessary attributes for QPLL/CPLL configuration
*  Supports shared transceiver mode
*  Supports dynamic reconfiguration
*  RX Eye Scan

Block Diagram
--------------------------------------------------------------------------------

The following diagram shows a GTXE2 Column, which contains four GT Quads. Each
quad contains a GTEX2_COMMON and four GTXE2_CHANNEL primitives.

.. image:: gtx_column.svg
   :align: center

Configuration Parameters
--------------------------------------------------------------------------------

.. hdl-parameters::

  * - XCVR_TYPE
    - | Define the current GT type:
      | GTXE2(0), GTHE3(1), GTHE4(2); on Versal GTYE5(11), GTYP(12), GTME5(13)
  * - QPLL_REFCLK_DIV
    - QPLL reference clock divider M, see User Guide for more info
  * - QPLL_FBDIV_RATIO
    - QPLL reference clock divider N ratio, see User Guide for more info
  * - QPLL_CFG
    - Configuration settings for QPLL, see User Guide for more info
  * - QPLL_FBDIV
    - QPLL reference clock divider N, see User Guide for more info
  * - CPLL_FBDIV
    - CPLL feedback divider N2 settings, see User Guide for more info
  * - CPLL_FBDIV_4_5
    - CPLL reference clock divider N1 settings, see User Guide for more info
  * - TX_NUM_OF_LANES
    - Number of transmit lanes.
  * - TX_OUT_DIV
    - CPLL/QPLL output clock divider D for the TX datapath, see User Guide for
      more info
  * - TX_CLK25_DIV
    - Divider for internal 25 MHz clock for the TX datapath, see User Guide
      for more info
  * - TX_LANE_INVERT
    - Per lane polarity inversion. Set the n-th bit to invert the polarity of
      the n-th transmit lane.
  * - RX_NUM_OF_LANES
    - Number of transmit lanes
  * - RX_OUT_DIV
    - CPLL/QPLL output clock divider D for the RX datapath, see User Guide for
      more info
  * - RX_CLK25_DIV
    - Divider for internal 25 MHz clock for the RX datapath, see User Guide
      for more info
  * - RX_DFE_LPM_CFG
    - Configure the GT use modes, LPM or DFE, see User Guide for more info
  * - RX_PMA_CFG
    - Search for PMA_RSV in User Guide for more info
  * - RX_CDR_CFG
    - Configure the RX clock data recovery circuit for GTXE2, see User Guide
      for more info
  * - RX_LANE_INVERT
    - Per lane polarity inversion. Set the n-th bit to invert the polarity of
      the n-th receive lane.

Interface
--------------------------------------------------------------------------------

Microprocessor clock and reset
^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^

.. list-table::
   :header-rows: 1

   * - Pin
     - Type
     - Description
   * - ``up_clk``
     - ``input``
     - System clock, running on 100 MHz
   * - ``up_rstn``
     - ``input``
     - System reset, the same as AXI memory map subordinate interface reset

PLL reference clock
^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^

.. list-table::
   :header-rows: 1

   * - Pin
     - Type
     - Description
   * - ``qpll_ref_clk_0``
     - ``input``
     - Reference clock for the QPLL
   * - ``cpll_ref_clk_0``
     - ``input``
     - Reference clock for the CPLL

RX interface
^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^

.. list-table::
   :header-rows: 1

   * - Pin
     - Type
     - Description
   * - ``rx_*_p``
     - ``input``
     - Positive differential serial data input
   * - ``rx_*_n``
     - ``input``
     - Negative differential serial data input
   * - ``rx_out_clk_*``
     - ``output``
     - Core logic clock output. Frequency = serial line rate/40
   * - ``rx_clk_*``
     - ``input``
     - Core logic clock loop-back input
   * - ``rx_charisk_*``
     - ``output[3:0]``
     - RX Char is K to the JESD204B IP
   * - ``rx_disperr_*``
     - ``output[3:0]``
     - RX disparity error to the JESD204B IP
   * - ``rx_notintable_*``
     - ``output[3:0]``
     - RX Not In Table to the JESD204B IP
   * - ``rx_data_*``
     - ``output[3:0]``
     - RX data to the JESD204B IP
   * - ``rx_calign_*``
     - ``input``
     - RX enable comma alignment from the JESD204B IP

TX interface
^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^

.. list-table::
   :header-rows: 1

   * - Pin
     - Type
     - Description
   * - ``tx_*_p``
     - ``output``
     - Positive differential serial output
   * - ``tx_*_n``
     - ``output``
     - Negative differential serial output
   * - ``tx_out_clk_*``
     - ``output``
     - Core logic clock output. Frequency = serial line rate/40
   * - ``tx_clk_*``
     - ``input``
     - Core logic clock loop-back input
   * - ``tx_charisk_*``
     - ``input[3:0]``
     - TX Char is K from the JESD204B IP
   * - ``tx_data_*``
     - ``input[31:0]``
     - TX data from the JESD204B IP

Common DRP Interface
^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^

.. list-table::
   :header-rows: 1

   * - Pin
     - Type
     - Description
   * - ``up_cm_*``
     - ``IO``
     - The common DRP interface, must be connected to the equivalent DRP ports
       of AXI_ADXCVR. This is a QUAD interface, shared by four transceiver
       lanes. This interface is available only if parameter QPLL_ENABLE is set
       to 0x1.

Channel DRP Interface
^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^

.. list-table::
   :header-rows: 1

   * - Pin
     - Type
     - Description
   * - ``up_rx_*``
     - ``IO``
     - The RX channel DRP interface, must be connected to the equivalent DRP ports
       of AXI_ADXCVR. This is a channel interface, one per each RX transceiver
       lane.
   * - ``up_tx_*``
     - ``IO``
     - The TX channel DRP interface, must be connected to the equivalent DRP ports
       of AXI_ADXCVR. This is a channel interface, one per each TX transceiver
       lane.

Eye Scan DRP Interface
^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^

.. list-table::
   :header-rows: 1

   * - Pin
     - Type
     - Description
   * - ``up_es_*``
     - ``IO``
     - The Eye-Scan DRP interface, must be connected to the equivalent DRP
       ports of UTIL_ADXCVR. This is a channel interface, one per each
       transceiver lane. This interface is available only if parameter
       TX_OR_RX_N is set to 0x0.

Design Guidelines
--------------------------------------------------------------------------------

.. note::
  Please refer to :ref:`Xilinx FPGAs Transceivers Wizard <xgt_wizard>`
  to generate the optimal parameters needed to configure the transceivers for
  your project.

AMD Versal devices
--------------------------------------------------------------------------------

On Versal the XCVR_TYPE selects GTYE5 (11), GTYP (12) or GTME5 (13). The
transceivers are not instantiated as primitives but through the AMD GT Wizard
(``gtwiz_versal``), so the core is a hierarchy instead of a single cell. For an
instance named ``<u>``:

-  ``<u>/core`` is the util_adxcvr itself, with the adapters between the Wizard
   ports and the JESD204 link layer, the BUFG_GTs of the link clocks, and the
   logic that combines the Wizards' PLL locks and reset done signals.
-  ``<u>/gt`` is the Wizard wrapper, generated by ``ad_xcvrcon`` and finalized
   at the end of the block design (``ad_xcvr_versal_finalize``) from the lanes
   that were connected. It holds only the Wizard instances and their port
   maps, and is written to ``<project>.gen/versal_xcvr/``.

The finalize step also sets SIM_DEVICE and the parameters that describe which
Wizard serves which quad and which link each lane belongs to (NUM_OF_WIZARDS,
QUAD_WIZARD, QUAD_HSCLK1, RX/TX_NUM_OF_LINKS, RX/TX_LANE_LINK and
RX/TX_CLK_LANES). The core sizes its Wizard-side ports from them.

The Wizard configuration follows from the XCVR_TYPE, LINK_MODE, lane rates and
REF_CLK_RATE parameters; there are no transceiver attributes to set. The
:ref:`AXI_ADXCVR <axi_adxcvr>` core controls the resets, selects the lane rate
and gives access to the quad registers, so no GPIOs are needed for the
transceiver resets. The ``up_cm_*`` interfaces do not exist on Versal, and of
the ``up_es_*`` interfaces only the eye scan reset is used; the eye scan itself
goes through the quad registers.

On GTYE5 and GTYP the generated Wizards also expose their LPM/DFE, PRBS,
polarity, eye scan reset and buffer status ports, and the core connects them
per lane. The GT attributes do not change.

-  RXLPMEN follows the LPM_DFE_N control of the lane's ``up_rx_*`` interface.
   The Wizard builds the GT for DFE, and ``ad_xcvr_versal_finalize`` sets
   LPM_OR_DFE_N to 0 on the RX axi_adxcvr instances, so the lanes start in DFE.
-  RXPRBSSEL, RXPRBSCNTRESET and TXPRBSSEL follow the PRBS controls of the
   lane's ``up_rx_*``/``up_tx_*`` interface. TXPRBSFORCEERR is reserved on
   Versal and is not connected. RXPRBSCNTRESET is
   held Low while the lane is in reset and until its reset is done. The core
   holds RXPRBSERR until the next PRBS counter reset and reports it, with
   RXPRBSLOCKED, on the lane's ``up_rx_*`` interface.
-  RX_LANE_INVERT and TX_LANE_INVERT bit n set RXPOLARITY and TXPOLARITY of
   lane n, the lane of the ``rx_n``/``tx_n`` serial pins, as on UltraScale.
-  EYESCANRESET follows the eye scan reset of the lane's ``up_es_*`` interface.
-  The core holds an RXBUFSTATUS underflow (3'b101) and overflow (3'b110) until
   the buffer status reset of the lane's ``up_rx_*`` interface and reports them
   on its bufstatus bits 0 and 1. TXBUFSTATUS[1], the TX FIFO over- or
   underflow, goes to both bufstatus bits of the ``up_tx_*`` interface.

GTME5 has none of these ports; the LPM and PRBS controls have no effect there,
and ``ad_xcvr_versal_finalize`` rejects a non-zero RX_LANE_INVERT or
TX_LANE_INVERT.

For GTME5 with 64B/66B the link clock is the reference clock, which must be
lane rate / 66, so REF_CLK_RATE has to be set to that value. The reference clock
buffer's ODIV2 output, through a BUFG_GT, is connected to the ``gtm_link_clk``
input, and finalize fails if it is not connected or if REF_CLK_RATE differs.

Physical constraints considerations
--------------------------------------------------------------------------------

The util_adxcvr allocates resources/quads (channels and common) sequentially.
Meaning, if you have 8 lanes it will insert two quads, 4 channels and a common
block for each quad.

Channels within a quad are tightly coupled to the common block, the placement of
the channel resources can be permuted within a quad and is affected by the
constraint file with the restriction that rx\_<N>_p/n connect to tx\_<N>_p/n
must connect to the same channel.

Supposing we have the following pin constraints and connections to the
util_adxcvr:

.. image:: xcvr_mapping_example.svg
   :align: center

So in this case we end up with a conflict during implementation:

.. image:: xcvr_conflict.svg
   :align: center

We have to ensure that in implementation the mapping is correct either by
rearranging the Rx connections

.. image:: xcvr_rx_rearrangement.svg
   :align: center

or by rearranging the Tx connections of the util_adxcvr:

.. image:: xcvr_tx_rearrangement.svg
   :align: center

In such cases, when rearrangement is required due placement constraints,
complementary reordering is required either in the converter device (lane
crossbars) or inside the FPGA between the physical and link layer, to connect
the logical lanes with the same index on both end of the link.

Software Guidelines
--------------------------------------------------------------------------------

The software can configure this core through the :ref:`AXI_ADXCVR <axi_adxcvr>` IP
core.

References
--------------------------------------------------------------------------------

-  :xilinx:`High Speed Serial <products/technology/high-speed-serial.html>`
-  :xilinx:`7 Series FPGAs GTX/GTH Transceivers <support/documentation/user_guides/ug476_7Series_Transceivers.pdf>`
-  :xilinx:`UltraScale Architecture GTH Transceivers <support/documentation/user_guides/ug576-ultrascale-gth-transceivers.pdf>`
-  :xilinx:`UltraScale Architecture GTY Transceivers <support/documentation/user_guides/ug578-ultrascale-gty-transceivers.pdf>`

More Information
--------------------------------------------------------------------------------

-  :ref:`JESD204B High-Speed Serial Interface Support <jesd204>`
