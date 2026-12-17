.. _aurora_eyescan:

AURORA-EYESCAN HDL reference design
===============================================================================

This reference design runs AMD Aurora 64B66B links on the transceivers of an
evaluation board and gives software the same transceiver view as the ADI
JESD204 designs: the statistical eye scan, PRBS and loopback of
:ref:`AXI_ADXCVR <axi_adxcvr>`, plus link status, error counters and a
PRBS-31 payload test from :ref:`axi_aurora_status` and
:ref:`aurora_prbs_gen_check`. The ``jesd-eye-scan-gtk`` application and the
Linux IIO drivers show the eye of each Aurora lane.

The Aurora core owns the transceivers (resets, clocks, lane rate).
:ref:`UTIL_ADXCVR_AURORA <util_adxcvr_aurora>` connects AXI_ADXCVR to them in
monitor-only mode (``LINK_OWNER_EXT = 1``).

Supported carriers
-------------------------------------------------------------------------------

.. list-table::
   :widths: 25 25 50
   :header-rows: 1

   * - Carrier
     - Transceivers
     - Links
   * - :xilinx:`ZCU102`
     - GTHE4, quad 230
     - two 1-lane links, SFP0 and SFP1
   * - :xilinx:`VPK180`
     - GTM, quad 111
     - one 4-lane link, QSFPDD3 (GT PRBS bit error rate, no eye scan)

.. toctree::
   :maxdepth: 1

   ZCU102 <zcu102>
   VPK180 <vpk180>

Building the HDL project
-------------------------------------------------------------------------------

The design is built like the other HDL reference designs, see
:ref:`build_hdl`. Each carrier page lists its build parameters.

.. shell::

   $cd hdl/projects/aurora_eyescan/zcu102
   $make

.. include:: ../common/more_information.rst

.. include:: ../common/support.rst
