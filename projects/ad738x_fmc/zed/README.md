<!-- no_no_os -->

# AD738X-FMC/ZED HDL Project

- VADJ with which it was tested in hardware: 2.5V

## Building the project

The parameters configurable through the `make` command, can be found below, as well as in the **system_project.tcl** file; it contains the default configuration.

```
cd projects/ad738x_fmc/zed
make
```

The overwritable parameters from the environment:

- FMC_N_PMOD - Selects the connector used for the ADC interface:
   - 1 - FMC (default)
   - 0 - PMOD JA (JA1 CS, JA2 SDO, JA3 SDOA, JA4 SCLK, JA7 SDOB, JA8 SDOC,
     JA9 SDOD/ALERT_N); supports all ALERT_SPI_N/NUM_OF_SDIO variants
     - Pmod bank is fixed at 3.3V: set the ADC board VIO to 3.3V
     - SCLK_R (FMC only) has no PMOD equivalent and is unused (echo_sclk=0)
     - Only the 1 SDI variant was tested in hardware; multi-lane PMOD is
       build-verified only

- ALERT_SPI_N - SDOD/ALERT pin can operate as a serial data output pin or alert indication output:
   - 0 - SDOD is a data lane (default)
   - 1 - ALERT. Requires NUM_OF_SDIO <= 2; the build fails otherwise.

- NUM_OF_SDIO - Defines the number of SDI lines used: 1, 2, 4 (device wire modes; other values fail the build)

Valid combinations:

| ALERT_SPI_N | NUM_OF_SDIO | Data lanes     | ALERT pin |
|-------------|-------------|----------------|-----------|
| 0           | 1           | SDOA           | -         |
| 0           | 2           | SDOA, SDOB     | -         |
| 0           | 4           | SDOA-SDOD      | -         |
| 1           | 1           | SDOA           | SDOD      |
| 1           | 2           | SDOA, SDOB     | SDOD      |
| 1           | 4           | build error    | -         |

Example: `make ALERT_SPI_N=1 NUM_OF_SDIO=2`

### Example configurations

#### Default configuration

This specific command is equivalent to running `make` only:

```
cd projects/ad738x_fmc/zed
make ALERT_SPI_N=0 NUM_OF_SDIO=1
```

Corresponding device tree: [zynq-zed-adv7511-ad7380.dts](https://github.com/analogdevicesinc/linux/blob/main/arch/arm/boot/dts/xilinx/zynq-zed-adv7511-ad7380.dts)

#### PMOD configuration

ADC connected on the ZedBoard PMOD JA connector (e.g. 4 SDI lanes with `NUM_OF_SDIO=4`):

```
cd projects/ad738x_fmc/zed
make FMC_N_PMOD=0 NUM_OF_SDIO=4
```

## ALERT (ALERT_SPI_N=1)

`axi_ad738x_alert` captures the ALERT_N pin (shared with SDOD). The pin is low
from the end of a conversion until the next CS fall (~780 ns at 1 MSPS), so
polling a GPIO can miss it. The IP keeps a sticky flag instead.

- Base address `0x44B10000`, interrupt `ps-10` (IRQ_F2P bit 10; bit 11 is the FMC I2C).
- Pin is synchronized with 2 FFs (ASYNC_REG set by the IP constraint
  `axi_ad738x_alert_constr.xdc`; no IOB packing, no glitch filter); a
  falling edge of ALERT_N sets ALERT_FLAG when ALERT_EN=1. Any low pulse
  sampled by the synchronizer counts. A same-cycle set and clear resolves to set.
- ALERT_EN gates new captures only; it does not clear the flag.
- Register decode is fully decoded (no aliases) and pipelined one cycle.

| Offset | Name     | Access | Description                                   |
|--------|----------|--------|-----------------------------------------------|
| 0x00   | VERSION  | R      | IP version                                    |
| 0x04   | ID       | R      | Instance ID parameter                         |
| 0x08   | SCRATCH  | R/W    | Scratch                                       |
| 0x10   | CONTROL  | R/W    | [0] ALERT_EN (reset 0)                        |
| 0x14   | IRQ_MASK | R/W    | [0] IRQ enable (reset 0)                      |
| 0x18   | STATUS   | R/W1C  | [0] ALERT_FLAG                                |
| 0x1C   | LIVE     | R      | [0] synchronized, active-high raw alert       |

`irq = ALERT_FLAG & IRQ_MASK`, registered (one cycle later; glitch-free).

Notes for software:
- An alert in frame k belongs to the data read in frame k+1 (readback latency).
- Thresholds (ADC regs 0x4/0x5) are common to all channels; defaults never
  fire, so valid values must be programmed. ALERT_EN in the ADC is Config1
  (0x1) bit 3.
- ALERT is valid for any SDO mode except 4-wire (Config2[9:8] = 0b10), i.e.
  1- and 2-wire. Datasheet p.33 says this; the 2021 text says 1-wire only.
  p.33 is followed.
- Pull-up on SDOD in ALERT builds (FMC and PMOD) and in PMOD SDOD-data builds;
  none on FMC 4-lane. It keeps the pin defined when not driven.
- Writes ignore `wstrb`: any write to STATUS with bit 0 set clears it, even a
  narrow (byte) write.
- ALERT builds target the 4-channel parts (ALERT on SDOD). GPIO 33 (EMIO) is the
  raw ALERT_N level, for upstream compatibility. GPIO 32 (SDOB/ALERT of
  2-channel parts) is not supported and reads 0.
- Pin ALERT_N reassertion is a new falling edge only after the pin has been
  released; a pin held low across a clear does not re-capture.

Enable order (driver):
1. ADC: set ALERT_EN, Config1 (0x1) bit 3 = 1 (SDO mode 1- or 2-wire).
2. FPGA: CONTROL.ALERT_EN = 1.
3. FPGA: write 1 to STATUS (W1C).
4. FPGA: IRQ_MASK = 1.

Why:
- Edges are captured only while FPGA ALERT_EN=1. Doing step 1 first keeps the
  undefined SDOD level and the SDOD -> ALERT switch from being captured.
- Step 3 clears a stale flag (earlier session) or an edge between steps 2
  and 3, so the IRQ is not raised by a past event when unmasked.
- 4-wire ADC mode on an ALERT bitstream drives data on SDOD: constant false
  captures. Don't use 4-wire on ALERT builds.

Testbench: lives in the testbenches repo, `testbenches/ip/axi_ad738x_alert` (text log).
