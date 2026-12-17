.. _aurora_prbs_gen_check:

Aurora PRBS Generator and Checker
================================================================================

.. hdl-component-diagram::

The :git-hdl:`aurora_prbs_gen_check <library/aurora_prbs_gen_check>` IP
generates a PRBS-31 payload for the user interface of an AMD Aurora 64B66B core
and checks the payload it receives. Its status goes to
:ref:`axi_aurora_status`.

Features
--------------------------------------------------------------------------------

* PRBS-31 (x^31 + x^28 + 1), an independent sequence for each 64-bit lane word
* AXI4-Stream master (TX) and slave (RX) at the Aurora user width,
  64 bits per lane
* Self-synchronizing checker: locks to the received sequence without a common
  start, then counts one error per corrupted word
* Single error injection

Files
--------------------------------------------------------------------------------

.. list-table::
   :header-rows: 1

   * - Name
     - Description
   * - :git-hdl:`library/aurora_prbs_gen_check/aurora_prbs_gen_check.v`
     - Verilog source for the IP
   * - :git-hdl:`library/aurora_prbs_gen_check/aurora_prbs_gen_check_ip.tcl`
     - Tcl source describing the IP for Vivado

Configuration Parameters
--------------------------------------------------------------------------------

.. hdl-parameters::

   * - NUM_OF_LANES
     - Number of Aurora lanes (1 to 16); the data width is 64 x NUM_OF_LANES.
   * - LOCK_WORDS
     - Consecutive words that continue the sequence before the checker locks.
   * - LOSS_WORDS
     - Consecutive word errors after which the checker unlocks and
       resynchronizes.

Interface
--------------------------------------------------------------------------------

.. hdl-interfaces::

Detailed Description
--------------------------------------------------------------------------------

All ports are in the ``clk`` domain, the Aurora ``user_clk``. Connect ``rst``
to the core ``sys_reset_out``, ``m_axis`` to ``USER_DATA_S_AXIS_TX`` and
``s_axis`` to ``USER_DATA_M_AXIS_RX``.

Generator
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

While ``enable`` is set, ``m_axis_tvalid`` is set and every accepted word
carries the next 64 bits of the lane's sequence, the first bit in bit 63. A
pulse on ``inject_err`` inverts bit 0 of lane 0 in the next accepted word.

Checker
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Unlocked, the checker predicts each word from the previous received word; after
LOCK_WORDS correct predictions in a row it locks. Locked, it runs its own copy
of the sequence, so a bit error makes exactly one word error, reported on
``err_pulse``. After LOSS_WORDS word errors in a row (for example, the far end
restarted) it unlocks and synchronizes again. ``word_valid`` pulses for every
received word, ``locked`` is set while all lanes are locked.

The Aurora user data ports are ``[0:63]``. Connect them directly: both
directions map the bits the same way, so two of these IPs on the two ends of a
link see the same sequence.
