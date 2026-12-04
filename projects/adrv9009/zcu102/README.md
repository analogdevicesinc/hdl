# ADRV9009/ZCU102 HDL Project

- VADJ with which it was tested in hardware: 1.8V

## Building the project

The parameters configurable through the `make` command, can be found below, as well as in the **system_project.tcl** file; it contains the default configuration.

```
cd projects/adrv9009/zcu102
make
```

If other configurations than the default one are desired, then the parameters from the HDL project (see below) need to be changed, as well as the Linux/no-OS project configurations.

New profiles other than the default one that we provide, can be generated using the [MATLAB Filter Wizard / Profile Generator for ADRV9009](https://www.analog.com/media/en/evaluation-boards-kits/evaluation-software/ADRV9008-x-ADRV9009-profile-config-tool-filter-wizard-v2.4.zip).

:warning: **Only JESD204B (8B10B) is supported for this project!**

### Overridable parameters

| Key | Default | Values and description |
| --- | --- | --- |
| TX_JESD_M | 4 | TX number of converters per link |
| TX_JESD_L | 4 | TX number of lanes per link |
| TX_JESD_S | 1 | TX number of samples per converter per frame |
| RX_JESD_M | 4 | RX number of converters per link |
| RX_JESD_L | 2 | RX number of lanes per link |
| RX_JESD_S | 1 | RX number of samples per converter per frame |
| RX_OS_JESD_M | 2 | RX_OS (RX Observation path) number of converters per link |
| RX_OS_JESD_L | 2 | RX_OS (RX Observation path) number of lanes per link |
| RX_OS_JESD_S | 1 | RX_OS (RX Observation path) number of samples per converter per frame |
| PLL_TYPE | QPLL0 | The PLL used for driving the XCVR link: `CPLL` / `QPLL0` / `QPLL1` |
| REF_CLK | 250 | Value of the reference clock [MHz] |
| LANE_RATE | 10 | Value of lane rate [Gbps] |

### Example configurations

#### [DEFAULT] Default configuration

This specific command is equivalent to running `make` only:

```
make TX_JESD_M=4 \
TX_JESD_L=4 \
TX_JESD_S=1 \
RX_JESD_M=4 \
RX_JESD_L=2 \
RX_JESD_S=1 \
RX_OS_JESD_M=2 \
RX_OS_JESD_L=2 \
RX_OS_JESD_S=1 \
PLL_TYPE=QPLL0 \
REF_CLK=250 \
LANE_RATE=10
```

Corresponding device tree: [zynqmp-zcu102-rev10-adrv9009-jesd204-fsm.dts](https://github.com/analogdevicesinc/linux/blob/main/arch/arm64/boot/dts/xilinx/zynqmp-zcu102-rev10-adrv9009-jesd204-fsm.dts)

Corresponding No-OS project: [adrv9009](https://github.com/analogdevicesinc/no-OS/tree/main/projects/adrv9009)
