# ADRV903X/ZCU102 HDL Project

- VADJ with which it was tested in hardware: 1.8V

## Building the project

The parameters configurable through the `make` command, can be found below, as well as in the **system_project.tcl** file; it contains the default configuration.

```
cd projects/adrv903x/zcu102
make
```

All of the RX/TX link modes can be found in the [ADRV9032R data sheet](https://www.analog.com/media/en/technical-documentation/data-sheets/adrv9032r.pdf). We offer support for only a few of them.

If other configurations are desired, then the parameters from the HDL project (see below) need to be changed, as well as the Linux/no-OS project configurations.

**Warning**: The JESD link mode is configured using the ADRV903x plugin from [ACE](https://wiki.analog.com/resources/tools-software/ace) application. The device tree is the same, regardless of the configuration: [zynqmp-zcu102-rev10-adrv9032r-nls.dts](https://github.com/analogdevicesinc/linux/blob/main/arch/arm64/boot/dts/xilinx/zynqmp-zcu102-rev10-adrv9032r-nls.dts)

### Overridable parameters

| Key | Default | Values and description |
| --- | --- | --- |
| JESD_MODE | 64B66B | Link layer encoder mode: `8B10B` (JESD204B) / `64B66B` (JESD204C) |
| ORX_ENABLE | 1 | Additional data path for RX-OS: `0` = disabled (profiles with RX-OS disabled), `1` = enabled (profiles with RX-OS enabled) |
| TX_LANE_RATE | 16.22 | Lane rate of the TX link [Gbps] |
| RX_LANE_RATE | 16.22 | Lane rate of the RX link [Gbps] |
| TX_NUM_LINKS | 1 | TX number of links |
| TX_JESD_M | 4 | TX number of converters per link |
| TX_JESD_L | 2 | TX number of lanes per link |
| TX_JESD_S | 1 | TX number of samples per converter per frame |
| TX_JESD_NP | 16 | TX number of bits per sample |
| TX_TPL_WIDTH | (empty) | TX TPL data path width in bits; empty = derived automatically |
| RX_NUM_LINKS | 1 | RX number of links |
| RX_JESD_M | 4 | RX number of converters per link |
| RX_JESD_L | 2 | RX number of lanes per link |
| RX_JESD_S | 1 | RX number of samples per converter per frame |
| RX_JESD_NP | 16 | RX number of bits per sample |
| RX_TPL_WIDTH | (empty) | RX TPL data path width in bits; empty = derived automatically |
| RX_OS_NUM_LINKS | 1 | RX_OS number of links |
| RX_OS_JESD_M | 4 | RX_OS number of converters per link |
| RX_OS_JESD_L | 2 | RX_OS number of lanes per link |
| RX_OS_JESD_S | 1 | RX_OS number of samples per converter per frame |
| RX_OS_JESD_NP | 16 | RX_OS number of bits per sample |
| RX_OS_TPL_WIDTH | (empty) | RX_OS TPL data path width in bits; empty = derived automatically |
| PLL_TYPE | QPLL0 | The PLL used for driving the XCVR link: `CPLL` / `QPLL0` / `QPLL1` |
| REF_CLK | 491.5151515 | Value of the reference clock [MHz] |
| LANE_RATE | 16.22 | Value of lane rate [Gbps] |
| XCVR_RX_PLL_TYPE | - | Optional RX-only XCVR PLL override: `CPLL` / `QPLL0` / `QPLL1`; if not set, PLL_TYPE is used |
| XCVR_RX_LANE_RATE | - | Optional RX-only XCVR lane rate override [Gbps]; if not set, LANE_RATE is used |
| XCVR_RX_REF_CLK | - | Optional RX-only XCVR reference clock override [MHz] (usually XCVR_RX_LANE_RATE/20 or XCVR_RX_LANE_RATE/40); if not set, REF_CLK is used |

### Example configurations

#### [DEFAULT] Default configuration

This specific command is equivalent to running `make` only:

```
make JESD_MODE=64B66B \
RX_LANE_RATE=16.22 \
TX_LANE_RATE=16.22 \
ORX_ENABLE=1 \
RX_NUM_LINKS=1 \
TX_NUM_LINKS=1 \
RX_OS_NUM_LINKS=1 \
RX_JESD_M=4 \
RX_JESD_L=2 \
RX_JESD_S=1 \
RX_JESD_NP=16 \
RX_OS_JESD_M=4 \
RX_OS_JESD_L=2 \
RX_OS_JESD_S=1 \
RX_OS_JESD_NP=16 \
TX_JESD_M=4 \
TX_JESD_L=2 \
TX_JESD_S=1 \
TX_JESD_NP=16 \
PLL_TYPE=QPLL0 \
REF_CLK=491.5151515 \
LANE_RATE=16.22
```

Corresponding device tree: [zynqmp-zcu102-rev10-adrv9032r-nls.dts](https://github.com/analogdevicesinc/linux/blob/main/arch/arm64/boot/dts/xilinx/zynqmp-zcu102-rev10-adrv9032r-nls.dts)

Corresponding No-OS project: [adrv903x](https://github.com/analogdevicesinc/no-OS/tree/main/projects/adrv903x)
