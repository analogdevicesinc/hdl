.. _util_adxcvr_aurora:

UTIL_ADXCVR_AURORA
================================================================================

.. hdl-component-diagram::
   :path: library/xilinx/util_adxcvr_aurora

The :git-hdl:`util_adxcvr_aurora <library/xilinx/util_adxcvr_aurora>` IP
connects an :ref:`AXI_ADXCVR <axi_adxcvr>` to the transceivers of a core that
owns them, such as AMD's Aurora 64B66B with ``TransceiverControl`` enabled and
the native DRP interface (``drp_mode = Native``). The other core instantiates
the GTs, resets them and provides their clocks. This IP gives AXI_ADXCVR
access to their DRP, eye scan, PRBS, loopback and TX driver controls.

On the AXI_ADXCVR side it has the same ``up_cm_0``, ``up_es_N`` and
``up_ch_N`` interfaces as :ref:`UTIL_ADXCVR <util_adxcvr>`, so the AXI_ADXCVR
connects to it the same way. Configure the AXI_ADXCVR with
``LINK_OWNER_EXT = 1`` and ``TX_OR_RX_N = 0`` (see
:ref:`axi_adxcvr external_link_owner`).

Features
--------------------------------------------------------------------------------

* Up to 16 lanes
* Eye-scan and channel DRP accesses arbitrated on one DRP port per lane; a
  request that finds the port busy waits for it instead of being dropped
* DRP on ``up_clk``, or on its own clock (``DRP_CLK_ASYNC``)
* PRBS select, counter reset and force error synchronized to the transceiver
  user clocks; PRBS error (sticky, while locked) and a derived PRBS lock back
  to ``up_clk``
* Loopback, RX equalizer mode and TX driver controls

Files
--------------------------------------------------------------------------------

.. list-table::
   :header-rows: 1

   * - Name
     - Description
   * - :git-hdl:`library/xilinx/util_adxcvr_aurora/util_adxcvr_aurora.v`
     - Verilog source for the IP top
   * - :git-hdl:`library/xilinx/util_adxcvr_aurora/util_adxcvr_aurora_lane.v`
     - Per-lane DRP arbitration, clock domain crossings and PRBS status
   * - :git-hdl:`library/xilinx/util_adxcvr/util_adxcvr_drp_arb.v`
     - DRP arbiter shared with UTIL_ADXCVR
   * - :git-hdl:`library/xilinx/util_adxcvr_aurora/util_adxcvr_aurora_constr.xdc`
     - Clock domain crossing constraints
   * - :git-hdl:`library/xilinx/util_adxcvr_aurora/util_adxcvr_aurora_ip.tcl`
     - Tcl source describing the IP for Vivado

Configuration Parameters
--------------------------------------------------------------------------------

.. hdl-parameters::
   :path: library/xilinx/util_adxcvr_aurora

   * - NUM_OF_LANES
     - Number of lanes (1 to 16).
   * - XCVR_TYPE
     - Transceiver type, see
       :git-hdl:`library/scripts/adi_xilinx_device_info_enc.tcl`. Set
       automatically from the device; informational, the logic does not
       depend on it. The AXI_ADXCVR ``XCVR_TYPE`` selects the eye-scan DRP
       addresses and must match the transceivers.
   * - DRP_ADDR_WIDTH
     - Width of the transceiver DRP address (10 for the GTHE4 DRP of Aurora
       64B66B).
   * - DRP_CLK_ASYNC
     - 0: the transceiver DRP is clocked by ``up_clk``. 1: it is clocked by
       ``drp_clk`` (the Aurora ``init_clk``), and the DRP accesses cross clock
       domains.

Interface
--------------------------------------------------------------------------------

.. hdl-interfaces::
   :path: library/xilinx/util_adxcvr_aurora

Detailed Description
--------------------------------------------------------------------------------

Connections to Aurora 64B66B
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

.. list-table::
   :header-rows: 1

   * - util_adxcvr_aurora
     - Aurora 64B66B
   * - ``gtN_drp``
     - ``GTN_DRP`` (native DRP, clocked by ``init_clk``)
   * - ``drp_clk``
     - ``init_clk``
   * - ``tx_clk``
     - ``user_clk_out`` (TXUSRCLK2)
   * - ``rx_clk``
     - ``gt_rxusrclk_out`` (RXUSRCLK2)
   * - ``loopback``, ``gt_txprbssel``, ``gt_rxprbssel``, ``gt_txprbsforceerr``,
       ``gt_rxprbscntreset``, ``gt_eyescanreset``, ``gt_rxlpmen``,
       ``gt_rxdfelpmreset``, ``gt_txdiffctrl``, ``gt_txpostcursor``,
       ``gt_txprecursor``
     - the ports of the same name
   * - ``gt_rxprbserr``, ``gt_rxresetdone``, ``gt_txresetdone``,
       ``gt_pll_lock``
     - the ports of the same name
   * - ``prbs_active``
     - ORed into ``reset_pb``

With ``TransceiverControl`` enabled the Aurora core drives the GT control ports
from its inputs, and unconnected inputs are tied to 0. Connect the TX driver and
equalizer outputs, so that the AXI_ADXCVR reset values (``TX_DIFFCTRL``,
``LPM_OR_DFE_N``) reach the GTs.

``gt_rxlpmen`` follows the AXI_ADXCVR LPM_DFE_N control. After each change
``gt_rxdfelpmreset`` resets the equalizer for 16 ``up_clk`` cycles.

The eye-scan engine does not program the eye-scan masks. A GT generated with
the eye scan off (as Aurora 64B66B does) needs ``ES_EYE_SCAN_EN``,
``ES_ERRDET_EN``, ``ES_QUAL_MASK`` and ``ES_SDATA_MASK`` set for its RX data
width, for example by an implementation constraint, see
:ref:`aurora_eyescan zcu102`.

The multi-lane control ports (PRBS select, TX driver) are the per-lane values
concatenated, lane 0 in the lowest bits. ``loopback`` is one 3-bit value for the
core, taken from lane 0; the AXI_ADXCVR loopback register is broadcast.

DRP arbitration
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Each lane has one DRP port, shared by the AXI_ADXCVR eye-scan engine and the
channel DRP registers. The arbiter (:git-hdl:`util_adxcvr_drp_arb.v
<library/xilinx/util_adxcvr/util_adxcvr_drp_arb.v>`, also used by UTIL_ADXCVR)
is instantiated with ``QUEUE_REQUESTS = 1``: a request that arrives while an
access is in progress waits and is issued next. Software can use the channel
DRP registers while an eye scan runs. The eye-scan engine has priority.

PRBS
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

The PRBS select reaches the TX side in ``tx_clk`` and the RX side in
``rx_clk``. A non-zero select replaces the Aurora data with the PRBS pattern
(the GT PRBS does not pass through the 64B/66B gearbox), so the Aurora channel
is expected to go down while it is set. Aurora 64B66B does not expose
RXPRBSLOCKED, so PRBSLOCKED (0x0184 bit 0) is derived: it is set after 1024
consecutive ``rx_clk`` cycles without ``gt_rxprbserr`` with a non-zero RX
select, and, like RXPRBSLOCKED, only cleared by a counter reset, an RX reset
(``gt_rxresetdone`` low) or a zero select. PRBSERR (bit 8) is set by an error
while PRBSLOCKED is set and is sticky until a PRBS counter reset. The checker
also reports errors on ``gt_rxprbserr`` while it acquires the pattern after a
select change, a counter reset or an RX reset; the transceiver error counter
(RX_PRBS_ERR_CNT, read over the DRP) does not count those, and neither does
PRBSERR.

``gt_txprbsforceerr`` is high for one ``tx_clk`` cycle per rising edge of the
AXI_ADXCVR force error bit, however long software leaves the bit set: the
transceiver inserts errors in every TXUSRCLK2 cycle the pin is high, so a
level would add an error count that depends on the time between the register
writes. One inject adds 2 to RX_PRBS_ERR_CNT (in a simulation of the Aurora
core's GTHE4, which counts 2 errors per TXUSRCLK2 cycle).

An RX reset also clears RX_PRBS_ERR_CNT. While the PRBS replaces the Aurora
data, the hot-plug logic of the Aurora core receives no clock compensation and
resets the RX data path every 2^24 ``init_clk`` cycles (335 ms at 50 MHz).
``prbs_active`` is high while any lane has a non-zero select; ORed into the
core's ``reset_pb``, it holds the core's link logic, including the hot-plug
counter, in reset. ``reset_pb`` does not reset the transceivers.

Register Map
--------------------------------------------------------------------------------

The IP has no registers. The transceivers are controlled through the
:ref:`AXI_ADXCVR <axi_adxcvr>` registers.

Software Guidelines
--------------------------------------------------------------------------------

The Linux AXI_ADXCVR driver detects the external link owner from bit 21 of
GENERIC_INFO and then only monitors the link. Usage example:
:ref:`aurora_eyescan`.
