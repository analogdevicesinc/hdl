# AD9081-FMCA-EBZ/ZCU102 HDL Project

- VADJ with which it was tested in hardware: 1.8V

## Building the project

The parameters configurable through the `make` command, can be found below, as well as in the **system_project.tcl** file; it contains the default configuration.

:warning: **When changing the default configuration, the timing_constr.xdc constraints should be updated as well!**

```
cd projects/ad9081_fmca_ebz/zcu102
make
```

All of the RX/TX link modes can be found in the [AD9081 data sheet](https://www.analog.com/media/en/technical-documentation/user-guides/ad9081-ad9082-ug-1578.pdf). We offer support for only a few of them.

If other configurations are desired, then the parameters from the HDL project (see below) need to be changed, as well as the Linux/no-OS project configurations.

### Overridable parameters

| Key               | Default | Values and description |
| ----------------- | ------- | --- |
| LANE_RATE         | 10      | XCVR lane rate [Gbps] |
| REF_CLK           | 500     | XCVR reference clock [MHz] |
| PLL_TYPE          | QPLL0   | XCVR PLL: `CPLL` / `QPLL0` / `QPLL1` |
| JESD_MODE         | 8B10B   | Link layer encoder mode: `8B10B` (JESD204B) / `64B66B` (JESD204C) |
| RX_LANE_RATE      | 10      | RX link lane rate [Gbps] (MxFE to FPGA) |
| TX_LANE_RATE      | 10      | TX link lane rate [Gbps] (FPGA to MxFE) |
| RX_JESD_M         | 8       | RX number of converters per link |
| RX_JESD_L         | 4       | RX number of lanes per link |
| RX_JESD_S         | 1       | RX number of samples per converter per frame |
| RX_JESD_NP        | 16      | RX number of bits per sample |
| RX_NUM_LINKS      | 1       | RX number of links, matches the number of MxFE devices |
| RX_TPL_WIDTH      | -       | RX transport layer data width; empty by default (derived from the link parameters) |
| TX_JESD_M         | 8       | TX number of converters per link |
| TX_JESD_L         | 4       | TX number of lanes per link |
| TX_JESD_S         | 1       | TX number of samples per converter per frame |
| TX_JESD_NP        | 16      | TX number of bits per sample |
| TX_NUM_LINKS      | 1       | TX number of links, matches the number of MxFE devices |
| TX_TPL_WIDTH      | -       | TX transport layer data width; empty by default (derived from the link parameters) |
| TDD_SUPPORT       | 0       | `1` enables external synchronization through TDD (requires SHARED_DEVCLK=1), `0` disabled |
| SHARED_DEVCLK     | 0       | `1` if the device clock is shared among devices, `0` otherwise |
| TDD_CHANNEL_CNT   | 2       | Number of TDD output channels |
| TDD_SYNC_WIDTH    | 32      | Width of the TDD internal sync counter (axi_tdd SYNC_COUNT_WIDTH) |
| TDD_SYNC_INT      | 1       | `1` enables the internal TDD sync source, `0` disabled |
| TDD_SYNC_EXT      | 0       | `1` enables the external TDD sync input, `0` disabled |
| TDD_SYNC_EXT_CDC  | 0       | `1` adds the CDC circuitry for the external sync signal, `0` disabled |
| XCVR_RX_PLL_TYPE  | -       | Optional RX-only XCVR PLL override: `CPLL` / `QPLL0` / `QPLL1`; if not set, PLL_TYPE is used |
| XCVR_RX_LANE_RATE | -       | Optional RX-only XCVR lane rate override [Gbps]; if not set, LANE_RATE is used |
| XCVR_RX_REF_CLK   | -       | Optional RX-only XCVR reference clock override [MHz] (usually XCVR_RX_LANE_RATE/20 or XCVR_RX_LANE_RATE/40); if not set, REF_CLK is used |

### Example configurations

#### [DEFAULT] JESD204B subclass 1, TX mode 9, RX mode 10, VCXO 100 MHz

This specific command is equivalent to running `make` only:

```
make JESD_MODE=8B10B \
RX_LANE_RATE=10 \
TX_LANE_RATE=10 \
RX_JESD_M=8 \
RX_JESD_L=4 \
RX_JESD_S=1 \
TX_JESD_M=8 \
TX_JESD_L=4 \
TX_JESD_S=1 \
PLL_TYPE=QPLL0 \
REF_CLK=500 \
LANE_RATE=10
```

Corresponding device tree: [zynqmp-zcu102-rev10-ad9081-m8-l4.dts](https://github.com/analogdevicesinc/linux/blob/main/arch/arm64/boot/dts/xilinx/zynqmp-zcu102-rev10-ad9081-m8-l4.dts)

#### JESD204B subclass 1, TX mode 17, RX mode 18, VCXO 100 MHz

```
make JESD_MODE=8B10B \
RX_LANE_RATE=15 \
TX_LANE_RATE=15 \
RX_JESD_M=4 \
RX_JESD_L=8 \
RX_JESD_S=1 \
TX_JESD_M=4 \
TX_JESD_L=8 \
TX_JESD_S=1 \
PLL_TYPE=QPLL0 \
REF_CLK=750 \
LANE_RATE=15
```

Corresponding device tree: [zynqmp-zcu102-rev10-ad9081.dts](https://github.com/analogdevicesinc/linux/blob/main/arch/arm64/boot/dts/xilinx/zynqmp-zcu102-rev10-ad9081.dts)

#### JESD204B subclass 1, TX mode 9, RX mode 10, VCXO 122.88 MHz

```
make JESD_MODE=8B10B \
RX_LANE_RATE=10 \
TX_LANE_RATE=10 \
RX_JESD_M=8 \
RX_JESD_L=4 \
RX_JESD_S=1 \
TX_JESD_M=8 \
TX_JESD_L=4 \
TX_JESD_S=1 \
PLL_TYPE=QPLL0 \
REF_CLK=500 \
LANE_RATE=10
```

Corresponding device tree: [zynqmp-zcu102-rev10-ad9081-m8-l4-vcxo122p88.dts](https://github.com/analogdevicesinc/linux/blob/main/arch/arm64/boot/dts/xilinx/zynqmp-zcu102-rev10-ad9081-m8-l4-vcxo122p88.dts)

#### JESD204B subclass 1, TX mode 9, RX mode 10, with TDD support

```
make JESD_MODE=8B10B \
RX_LANE_RATE=10 \
TX_LANE_RATE=10 \
RX_JESD_M=8 \
RX_JESD_L=4 \
RX_JESD_S=1 \
TX_JESD_M=8 \
TX_JESD_L=4 \
TX_JESD_S=1 \
TDD_SUPPORT=1 \
SHARED_DEVCLK=1 \
PLL_TYPE=QPLL0 \
REF_CLK=500 \
LANE_RATE=10
```

Corresponding device tree: [zynqmp-zcu102-rev10-ad9081-m8-l4-tdd.dts](https://github.com/analogdevicesinc/linux/blob/main/arch/arm64/boot/dts/xilinx/zynqmp-zcu102-rev10-ad9081-m8-l4-tdd.dts)

#### JESD204B subclass 1, TX mode 9, RX mode 10, on AD9081-FMCA-EBZ rev. C with 100 MHz VCXO, using QPLL for both ADXCVR instances

```
make JESD_MODE=8B10B \
RX_LANE_RATE=11.5 \
TX_LANE_RATE=11.5 \
RX_JESD_M=8 \
RX_JESD_L=4 \
RX_JESD_S=1 \
TX_JESD_M=8 \
TX_JESD_L=4 \
TX_JESD_S=1 \
PLL_TYPE=QPLL0 \
REF_CLK=575 \
LANE_RATE=11.5
```

Corresponding device tree: [zynqmp-zcu102-rev10-ad9081-m8-l4-qpllrx.dts](https://github.com/analogdevicesinc/linux/blob/main/arch/arm64/boot/dts/xilinx/zynqmp-zcu102-rev10-ad9081-m8-l4-qpllrx.dts)

#### JESD204B subclass 1, TX mode 9, RX mode 10, overlay

```
make JESD_MODE=8B10B \
RX_LANE_RATE=5.76 \
TX_LANE_RATE=5.76 \
RX_JESD_M=8 \
RX_JESD_L=4 \
RX_JESD_S=1 \
TX_JESD_M=8 \
TX_JESD_L=4 \
TX_JESD_S=1 \
PLL_TYPE=QPLL0 \
REF_CLK=288 \
LANE_RATE=5.76
```

Corresponding device tree: [zynqmp-zcu102-rev10-ad9081-m8-l4-overlay.dts](https://github.com/analogdevicesinc/linux/blob/main/arch/arm64/boot/dts/xilinx/zynqmp-zcu102-rev10-ad9081-m8-l4-overlay.dts)

#### JESD204B subclass 1, TX mode 9, RX mode 4

```
make JESD_MODE=8B10B \
RX_LANE_RATE=2 \
TX_LANE_RATE=4 \
RX_JESD_M=8 \
RX_JESD_L=2 \
RX_JESD_S=1 \
TX_JESD_M=8 \
TX_JESD_L=4 \
TX_JESD_S=1 \
PLL_TYPE=QPLL0 \
REF_CLK=100 \
LANE_RATE=4 \
XCVR_RX_PLL_TYPE=CPLL \
XCVR_RX_LANE_RATE=2
```

Corresponding device tree: [zynqmp-zcu102-rev10-ad9081-204b-txmode9-rxmode4.dts](https://github.com/analogdevicesinc/linux/blob/main/arch/arm64/boot/dts/xilinx/zynqmp-zcu102-rev10-ad9081-204b-txmode9-rxmode4.dts)

#### JESD204C subclass 1, TX mode 0, RX mode 1

```
make JESD_MODE=64B66B \
RX_LANE_RATE=5.98 \
TX_LANE_RATE=11.96 \
RX_JESD_M=8 \
RX_JESD_L=1 \
RX_JESD_S=1 \
RX_JESD_NP=12 \
TX_JESD_M=8 \
TX_JESD_L=1 \
TX_JESD_S=1 \
TX_JESD_NP=12 \
PLL_TYPE=QPLL0 \
REF_CLK=181.25 \
LANE_RATE=11.96
```

Corresponding device tree: [zynqmp-zcu102-rev10-ad9081-204c-txmode0-rxmode1.dts](https://github.com/analogdevicesinc/linux/blob/main/arch/arm64/boot/dts/xilinx/zynqmp-zcu102-rev10-ad9081-204c-txmode0-rxmode1.dts)

Corresponding No-OS project: [ad9081](https://github.com/analogdevicesinc/no-OS/tree/main/projects/ad9081)
