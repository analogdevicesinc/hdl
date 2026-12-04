<!-- no_no_os -->

# ADRV9371X/ZCU102 HDL Project

- VADJ with which it was tested in hardware: 1.8V

## Building the project

```
cd projects/adrv9371x/zcu102
make
```

If other configurations are desired, then the parameters from the HDL project (see below) need to be changed, as well as the Linux/no-OS project configurations.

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
| PLL_TYPE | CPLL | The PLL used for driving the XCVR link: `CPLL` / `QPLL0` / `QPLL1` |
| REF_CLK | 125 | Value of the reference clock [MHz] |
| LANE_RATE | 5 | Value of lane rate [Gbps] |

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
PLL_TYPE=CPLL \
REF_CLK=125 \
LANE_RATE=5
```

Corresponding device tree: [zynqmp-zcu102-rev10-adrv9371-jesd204-fsm.dts](https://github.com/analogdevicesinc/linux/blob/main/arch/arm64/boot/dts/xilinx/zynqmp-zcu102-rev10-adrv9371-jesd204-fsm.dts)
