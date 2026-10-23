.. _spi_engine execution:

SPI Engine Execution Module
================================================================================

.. hdl-component-diagram::

The :git-hdl:`SPI Engine Execution <library/spi_engine/spi_engine_execution>`
IP core is the heart of the SPI Engine framework.
It is responsible for handling a SPI Engine control stream and translates it
into low-level SPI bus transactions.

Files
-------------------------------------------------------------------------------

.. list-table::
   :widths: 25 75
   :header-rows: 1

   * - Name
     - Description
   * - :git-hdl:`library/spi_engine/spi_engine_execution/spi_engine_execution.v`
     - Verilog source for the peripheral.
   * - :git-hdl:`library/spi_engine/spi_engine_execution/spi_engine_execution_ip.tcl`
     - TCL script to generate the Vivado IP-integrator project for the peripheral.

.. _spi_engine execution configuration-parameters:

Configuration Parameters
--------------------------------------------------------------------------------

.. hdl-parameters::

   * - NUM_OF_CS
     - Number of chip-select signals for the SPI bus (min: 1, max: 8).
   * - DEFAULT_SPI_CFG
     - Reset configuration value for the
       :ref:`spi_engine spi-configuration-register`
   * - DEFAULT_CLK_DIV
     - Reset configuration value for the
       :ref:`spi_engine prescaler-configuration-register`
   * - DATA_WIDTH
     - Data width of the parallel data stream. Will define the transaction's
       granularity. Supported values: 8/16/24/32
   * - NUM_OF_SDIO
     - Number of multiple SDI/SDO lines, (min: 1, max: 8)
   * - SDO_DEFAULT
     - Default level for the MOSI lines
   * - ECHO_SCLK
     - Flag to indicate the usage of Echo SCLK
   * - SDI_DELAY
     - Delay for the SDI lines, in number of core clock cycles (0 to 3).
       Applies when :code:`ECHO_SCLK` is 0.
   * - DDR_EN
     - Flag to indicate the usage of DDR mode.
   * - FPGA_TECHNOLOGY
     - FPGA technology, set automatically from the target part number on
       Xilinx and Intel. It selects the IDDR primitive used when both
       :code:`DDR_EN` and :code:`ECHO_SCLK` are set; otherwise it has no
       effect. The values supported in DDR mode are: Xilinx 7series (1),
       ultrascale (2) and ultrascale+ (3); Intel Cyclone V (101); Lattice
       Nexus (201). Any other value, including the default of 0 shown in the
       table, uses a behavioral (inferred logic) model instead of a device
       primitive. On Lattice the default is 201.

DDR Mode
--------------------------------------------------------------------------------

When the :code:`DDR_EN` parameter is 1 and the ``ddr_en`` bit of the
:ref:`spi_engine spi-configuration-register` is set, data is transferred on
both SCLK edges, one bit per edge, on SDO and SDI. In SDR mode the bit counter
advances once per SCLK period. In DDR mode it advances on every SCLK edge, so a
word takes half as many SCLK periods. :code:`DATA_WIDTH` must be even.

SCLK is derived from the core clock. With the default prescaler it is the core
clock divided by 2, so in DDR mode a new bit is moved on every core clock
cycle.

Without :code:`ECHO_SCLK`, SDI is sampled in the core clock domain on both
edges, and :code:`SDI_DELAY` can move the sampling point. With
:code:`ECHO_SCLK` enabled, SDI is captured by an input DDR primitive
(``ad_iddr``) clocked by the echo clock, and the primitive is selected by
:code:`FPGA_TECHNOLOGY`.

When :code:`ECHO_SCLK` and :code:`DDR_EN` are both enabled, SDI is captured in
the echo clock domain on both edges. The input delays of the SDI pins must be
constrained against the echo clock for both the rising and the falling edge.
The IP generates the false paths for its internal clock-domain crossings. For
an example, see the :ref:`ad4630_fmc` page.

Signal and Interface Pins
--------------------------------------------------------------------------------

.. hdl-interfaces::

   * - clk
     - All other signals are synchronous to this clock.
   * - resetn
     - Resets the internal state machine of the core.
   * - ctrl
     - :ref:`spi_engine control-interface` subordinate.
       SPI Engine Control stream that contains commands and data for the
       execution module.
   * - s_offload_active_ctrl
     - | Defines whether offload mode is active or not (active high).
   * - spi
     - :ref:`spi_engine spi-bus-interface` controller.
       Low-level SPI bus interface that is controlled by peripheral.

Theory of Operation
--------------------------------------------------------------------------------

The SPI Engine Execution module implements the physical access to the SPI bus.
It implements a small but powerful programmable state machine that translates a
SPI Engine command stream into low-level SPI bus access.

Communication with a command stream generator happens via the ``ctrl``
interface and the low-level SPI access is handled on the ``spi`` interface.

Internally the SPI Engine execution module consists of an instruction encoder
that translates the incoming commands into an internal control signal, a
multi-function counter and compares unit that is responsible for handling the
timing and a shift register which holds the received and transmitted SPI data.

The shift register has a different behavior for offload and FIFO mode. Offload
mode needs to have all of its lanes active for allowing prefetch of data,
otherwise it is going to wait for the write instruction. That is controlled
through the ``s_offload_active_ctrl`` interface.

The module has an optional programmable pre-scaler register that can be used to
divide the external clock to the counter and compare unit.

.. image:: spi_engine.svg
