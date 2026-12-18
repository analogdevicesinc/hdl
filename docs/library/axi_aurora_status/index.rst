.. _axi_aurora_status:

AXI Aurora Status
================================================================================

.. hdl-component-diagram::

The :git-hdl:`AXI Aurora Status <library/axi_aurora_status>` IP reports the
status of an AMD Aurora 64B66B core, counts its errors and the errors of an
:ref:`aurora_prbs_gen_check` payload checker, and drives the core resets
(``pma_init``, ``reset_pb``).

Features
--------------------------------------------------------------------------------

* Link status: channel up, lane up, PLL and MMCM lock, reset done, hard error
* Free-running error counters (soft error cycles, hard errors, link drops,
  payload word errors) and a 64-bit payload word counter, cleared together
  from software
* User clock watchdog
* ``pma_init`` and ``reset_pb`` control, held while the AXI interface is in
  reset
* Payload generator enable and single error injection
* Optional transceiver reset recovery (``GT_RECOVERY``): ``pma_init`` is pulsed
  if the Aurora PLL lock stays low, and after a transceiver PRBS test
* Optional transceiver PRBS controls (``GT_PRBS_CTRL``), for cores without
  :ref:`AXI_ADXCVR <axi_adxcvr>`
* AXI4-Lite register interface, 4 KiB

Files
--------------------------------------------------------------------------------

.. list-table::
   :header-rows: 1

   * - Name
     - Description
   * - :git-hdl:`library/axi_aurora_status/axi_aurora_status.v`
     - Verilog source for the IP
   * - :git-hdl:`library/axi_aurora_status/axi_aurora_status_constr.xdc`
     - Clock domain crossing constraints
   * - :git-hdl:`library/axi_aurora_status/axi_aurora_status_ip.tcl`
     - Tcl source describing the IP for Vivado

Configuration Parameters
--------------------------------------------------------------------------------

.. hdl-parameters::

   * - ID
     - Instance identification number.
   * - NUM_OF_LANES
     - Number of Aurora lanes (1 to 16).
   * - PAYLOAD_CHECKER
     - 1 if a payload generator and checker is connected (SYNTH bit 8).
   * - GT_PRBS_CTRL
     - 1 to drive the transceiver PRBS controls from CONTROL [15:12] and
       ACTION [3:2] (SYNTH bit 9).
   * - GT_RECOVERY
     - 1 to pulse ``pma_init`` when ``gt_pll_lock`` stays low (SYNTH bit 10).
       See `Transceiver reset recovery`_.
   * - GT_RECOVERY_WAIT_BITS
     - ``gt_pll_lock`` must stay low for 2^GT_RECOVERY_WAIT_BITS ``up_clk``
       cycles before a recovery (default 24, 168 ms at 100 MHz).
   * - GT_RECOVERY_PULSE_BITS
     - A recovery asserts ``reset_pb`` for 2^GT_RECOVERY_PULSE_BITS ``up_clk``
       cycles and ``pma_init`` for the first half (default 16, 655 us at
       100 MHz).
   * - WATCHDOG_BITS
     - The user clock is reported stopped after 2^WATCHDOG_BITS ``up_clk``
       cycles without a user clock heartbeat (one every 256 user clock
       cycles).

Interface
--------------------------------------------------------------------------------

.. hdl-interfaces::

Detailed Description
--------------------------------------------------------------------------------

Clock domains
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

* ``s_axi_aclk``: the registers.
* ``user_clk``: the Aurora status and error inputs, the payload checker
  inputs, ``payload_enable``, ``payload_inject_err`` and ``reset_pb``.
* ``init_clk``: ``pma_init``.
* ``gt_prbs_clk``: the transceiver PRBS controls (``GT_PRBS_CTRL = 1``).

The error events are counted in ``user_clk`` by free-running counters, which
cross to ``s_axi_aclk`` in Gray code. Clearing the counters stores their
current values in ``s_axi_aclk`` and the registers read the difference, so a
clear needs no running user clock. LINK_DROPS counts the falling edges of
``channel_up`` in ``s_axi_aclk``; a user clock that stops counts as a drop.

The 64-bit PAYLOAD_WORDS counter is read in two parts: reading
PAYLOAD_WORDS_LO stores the high part of the same value for PAYLOAD_WORDS_HI.
Read LO first.

Resets
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

``pma_init`` follows CONTROL [0]. ``reset_pb`` follows CONTROL [1] or [0], so
it is asserted around ``pma_init`` as Aurora requires. ``reset_pb`` asserts
asynchronously and releases on ``user_clk``, so it can be asserted while the
user clock is stopped. Both are asserted while ``s_axi_aresetn`` is low.

Transceiver reset recovery
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

The Aurora 64B66B ``gt_pll_lock`` output is the AND of the transceiver PLL
lock and the TX and RX reset done flags of its transceiver reset helper. That
helper clears its reset done flags when the PLL loses lock after the reset
sequence (for example while the reference clock is reprogrammed or glitches)
and only sets them again after ``pma_init``, even when the PLL relocks: the
core stays down until software pulses ``pma_init``.

With ``GT_RECOVERY = 1``, the core does that itself: when ``gt_pll_lock`` stays
low for 2^GT_RECOVERY_WAIT_BITS ``up_clk`` cycles while CONTROL [0] is 0, it
asserts ``reset_pb`` for 2^GT_RECOVERY_PULSE_BITS cycles and ``pma_init`` for
the first half of them, so ``reset_pb`` is released after ``pma_init``. If the
lock does not come back, the recovery repeats at the same interval. GT_RECOVERIES
counts the pulses; CONTROL [8] disables the recovery, and a write of 0 keeps
it enabled.

A core without that reset helper (for example on a Versal GTM, where the
transceiver wizard is outside the Aurora core) drives ``gt_pll_lock`` from
the lock of the PLL its channels use and the TX and RX reset done of the
interface, and sets GT_RECOVERY_WAIT_BITS above the reset done timeout of
the transceiver reset controller.

With ``GT_PRBS_CTRL = 1`` as well, the same pulse follows every CONTROL
[15:12] change to 0 (see `Transceiver PRBS`_), and GT_RECOVERIES counts it.
A transceiver reset may also undo transceiver settings software made
through its register interface (a loopback mode, for example).

Payload
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

CONTROL [4] enables the payload generator (reset value 1). ACTION [1] makes the
generator invert one bit of the next transmitted word, which the checker at the
far end counts as one payload error.

Transceiver PRBS
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

With ``GT_PRBS_CTRL = 1``, CONTROL [15:12] drives ``gt_prbs_sel``. ACTION [2]
drives ``gt_prbs_cnt_reset`` high for 8 ``gt_prbs_clk`` cycles, so a
transceiver that samples it in another clock domain still sees it. ACTION [3]
gives one ``gt_prbs_clk`` pulse on ``gt_prbs_force_err``. With ``GT_PRBS_CTRL = 0`` these bits read 0 and have no
effect, and the outputs are 0.

The GT PRBS generator and checker do not pass through the 64B/66B gearbox, so
while a PRBS is selected the transceivers carry no Aurora data and the Aurora
channel is expected to go down. ``reset_pb`` is held while CONTROL [15:12] is
not 0, so the Aurora core requests no link resets during the test.

On a Versal GTM the channel does not come back after the select returns to 0
without a transceiver reset (``reset_pb`` alone does not bring it back). With
``GT_RECOVERY = 1`` the core pulses ``pma_init`` when CONTROL [15:12] goes to
0, unless CONTROL [8] is set or CONTROL [0] is written to 1 in the same write;
otherwise software pulses CONTROL [0] after the test.

Register Map
--------------------------------------------------------------------------------

.. hdl-regmap::
   :name: axi_aurora_status
   :no-type-info:

Software Guidelines
--------------------------------------------------------------------------------

Check MAGIC (``0x41555241``, "AURA") and VERSION before use. The Linux
``axi-aurora-status`` driver (compatible ``adi,axi-aurora-status-1.0``) exposes
the status and counters as IIO attributes. Usage example: :ref:`aurora_eyescan`.
