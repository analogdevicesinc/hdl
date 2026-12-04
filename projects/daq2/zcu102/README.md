<!-- no_no_os -->

# DAQ2/ZCU102 HDL Project

- VADJ with which it was tested in hardware: 1.8V

## Building the project

The parameters configurable through the `make` command, can be found below, as well as in the **system_project.tcl** file; it contains the default configuration.

```
cd projects/daq2/zcu102
make
```

This device operates in single link JESD204B mode, meaning 8b10b link layer encoding, using the ADI IP as Physical layer.

All of the RX link modes can be found in the [AD9680 data sheet](https://www.analog.com/media/en/technical-documentation/data-sheets/AD9680.pdf), Table 26. We offer support for only a few of them.

All of the TX link modes can be found in the [AD9144 data sheet](https://www.analog.com/media/en/technical-documentation/data-sheets/AD9144.pdf), Table 35. We offer support for only a few of them.

If other configurations are desired, then the parameters from the HDL project (see below) need to be changed, as well as the Linux/no-OS project configurations.

### Overridable parameters

| Key | Default | Values and description |
| --- | --- | --- |
| RX_JESD_M | 2 | RX number of converters per link |
| RX_JESD_L | 4 | RX number of lanes per link |
| RX_JESD_S | 1 | RX number of samples per converter per frame |
| TX_JESD_M | 2 | TX number of converters per link |
| TX_JESD_L | 4 | TX number of lanes per link |
| TX_JESD_S | 1 | TX number of samples per converter per frame |
| PLL_TYPE | QPLL0 | The PLL used for driving the XCVR link: `CPLL` / `QPLL0` / `QPLL1` |
| REF_CLK | 500 | Value of the reference clock [MHz] |
| LANE_RATE | 10 | Value of lane rate [Gbps] |

### Example configurations

#### [DEFAULT] Default configuration

This specific command is equivalent to running `make` only:

```
make RX_JESD_M=2 \
RX_JESD_L=4 \
RX_JESD_S=1 \
TX_JESD_M=2 \
TX_JESD_L=4 \
TX_JESD_S=1 \
PLL_TYPE=QPLL0 \
REF_CLK=500 \
LANE_RATE=10
```

Corresponding device tree: [zynqmp-zcu102-rev10-fmcdaq2.dts](https://github.com/analogdevicesinc/linux/blob/main/arch/arm64/boot/dts/xilinx/zynqmp-zcu102-rev10-fmcdaq2.dts)

#### TX, RX M=4 L=4

```
make RX_JESD_M=4 \
RX_JESD_L=4 \
RX_JESD_S=1 \
TX_JESD_M=4 \
TX_JESD_L=4 \
TX_JESD_S=1 \
PLL_TYPE=QPLL0 \
REF_CLK=500 \
LANE_RATE=10
```

Corresponding device tree: [zynqmp-zcu102-rev10-fmcdaq2_m4_l4.dts](https://github.com/analogdevicesinc/linux/blob/main/arch/arm64/boot/dts/xilinx/zynqmp-zcu102-rev10-fmcdaq2_m4_l4.dts)
