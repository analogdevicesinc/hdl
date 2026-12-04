# AD9083-EVB/ZCU102 HDL Project

- VADJ with which it was tested in hardware: 1.8V

## Building the project

```
cd projects/ad9083_evb/zcu102
make
```

All of the RX link modes can be found in the [AD9083 data sheet](https://www.analog.com/media/en/technical-documentation/data-sheets/ad9083.pdf). We offer support for only a few of them.

:warning: **Only JESD204B (8B10B) is supported for this project!**

### Overridable parameters

| Key        | Default | Values and description |
| ---------- | ------- | --- |
| LANE_RATE  | 10      | XCVR lane rate [Gbps] |
| REF_CLK    | 500     | XCVR reference clock [MHz] |
| PLL_TYPE   | QPLL0   | XCVR PLL: `CPLL` / `QPLL0` / `QPLL1` |
| RX_JESD_L  | 4       | RX number of lanes per link |
| RX_JESD_M  | 16      | RX number of converters per link |
| RX_JESD_S  | 1       | RX number of samples per converter per frame |
| RX_JESD_NP | 16      | RX number of bits per sample |

### Example configurations

#### [DEFAULT] Default configuration

This specific command is equivalent to running `make` only:

```
make RX_JESD_L=4 \
RX_JESD_M=16 \
RX_JESD_S=1 \
RX_JESD_NP=16 \
PLL_TYPE=QPLL0 \
REF_CLK=500 \
LANE_RATE=10
```

Corresponding device tree: [zynqmp-zcu102-rev10-ad9083-fmc-ebz.dts](https://github.com/analogdevicesinc/linux/blob/main/arch/arm64/boot/dts/xilinx/zynqmp-zcu102-rev10-ad9083-fmc-ebz.dts)

Corresponding No-OS project: [ad9083](https://github.com/analogdevicesinc/no-OS/tree/main/projects/ad9083)
