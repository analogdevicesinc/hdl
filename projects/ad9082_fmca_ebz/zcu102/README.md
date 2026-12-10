<!-- no_no_os -->

# AD9082-FMCA-EBZ/ZCU102 HDL Project

- VADJ with which it was tested in hardware: 1.8V

## Building the project

The parameters configurable through the `make` command, can be found below, as well as in the **system_project.tcl** file; it contains the default configuration.

:warning: **When changing the default configuration, the ../../ad9081_fmca_ebz/zcu102/timing_constr.xdc constraints should be updated as well!**

```
cd projects/ad9082_fmca_ebz/zcu102
make
```

All of the RX/TX link modes can be found in the [AD9082 data sheet](https://www.analog.com/media/en/technical-documentation/user-guides/ad9081-ad9082-ug-1578.pdf). We offer support for only a few of them.

:warning: **Only JESD204B (8B10B) is supported for this carrier!**

### Overridable parameters

| Key               | Default | Values and description |
| ----------------- | ------- | --- |
| LANE_RATE         | 15      | XCVR lane rate [Gbps] |
| REF_CLK           | 750     | XCVR reference clock [MHz] |
| PLL_TYPE          | QPLL0   | XCVR PLL: `CPLL` / `QPLL0` / `QPLL1` |
| JESD_MODE         | 8B10B   | Link layer encoder mode: `8B10B` (JESD204B) / `64B66B` (JESD204C) |
| RX_LANE_RATE      | 15      | RX link lane rate [Gbps] (MxFE to FPGA) |
| TX_LANE_RATE      | 15      | TX link lane rate [Gbps] (FPGA to MxFE) |
| RX_JESD_M         | 4       | RX number of converters per link |
| RX_JESD_L         | 8       | RX number of lanes per link |
| RX_JESD_S         | 1       | RX number of samples per converter per frame |
| RX_JESD_NP        | 16      | RX number of bits per sample |
| RX_NUM_LINKS      | 1       | RX number of links, matches the number of MxFE devices |
| RX_TPL_WIDTH      | -       | RX transport layer data width; empty by default (derived from the link parameters) |
| TX_JESD_M         | 4       | TX number of converters per link |
| TX_JESD_L         | 8       | TX number of lanes per link |
| TX_JESD_S         | 1       | TX number of samples per converter per frame |
| TX_JESD_NP        | 16      | TX number of bits per sample |
| TX_NUM_LINKS      | 1       | TX number of links, matches the number of MxFE devices |
| TX_TPL_WIDTH      | -       | TX transport layer data width; empty by default (derived from the link parameters) |
| XCVR_RX_PLL_TYPE  | -       | Optional RX-only XCVR PLL override: `CPLL` / `QPLL0` / `QPLL1`; if not set, PLL_TYPE is used |
| XCVR_RX_LANE_RATE | -       | Optional RX-only XCVR lane rate override [Gbps]; if not set, LANE_RATE is used |
| XCVR_RX_REF_CLK   | -       | Optional RX-only XCVR reference clock override [MHz] (usually XCVR_RX_LANE_RATE/20 or XCVR_RX_LANE_RATE/40); if not set, REF_CLK is used |

### Example configurations

#### [DEFAULT] JESD204B, TX mode 17, RX mode 18, subclass 1

This specific command is equivalent to running `make` only:

```
make JESD_MODE=8B10B \
RX_LANE_RATE=15 \
TX_LANE_RATE=15 \
RX_JESD_M=4 \
RX_JESD_L=8 \
RX_JESD_S=1 \
RX_JESD_NP=16 \
RX_NUM_LINKS=1 \
TX_JESD_M=4 \
TX_JESD_L=8 \
TX_JESD_S=1 \
TX_JESD_NP=16 \
TX_NUM_LINKS=1 \
PLL_TYPE=QPLL0 \
REF_CLK=750 \
LANE_RATE=15
```

Corresponding device tree: [zynqmp-zcu102-rev10-ad9082-m4-l8.dts](https://github.com/analogdevicesinc/linux/blob/main/arch/arm64/boot/dts/xilinx/zynqmp-zcu102-rev10-ad9082-m4-l8.dts)


#### JESD204C, TX mode 20, RX mode 19, subclass 1

```
make JESD_MODE=64B66B \
RX_LANE_RATE=11.88 \
TX_LANE_RATE=11.88 \
RX_JESD_M=1 \
RX_JESD_S=4 \
TX_JESD_M=1 \
TX_JESD_S=4 \
REF_CLK=720 \
LANE_RATE=11.88
```

Corresponding device tree: [zynqmp-zcu102-rev10-ad9082-m1-l8.dts](https://github.com/analogdevicesinc/linux/blob/main/arch/arm64/boot/dts/xilinx/zynqmp-zcu102-rev10-ad9082-m1-l8.dts)

#### AD9082 single link, JESD204C, TX mode 22, RX mode 23

```
make JESD_MODE=64B66B \
RX_LANE_RATE=11.88 \
TX_LANE_RATE=11.88 \
RX_JESD_M=2 \
RX_JESD_L=2 \
RX_JESD_S=4 \
RX_JESD_NP=12 \
TX_JESD_M=2 \
TX_JESD_L=2 \
TX_JESD_S=2 \
TX_JESD_NP=12 \
REF_CLK=360 \
LANE_RATE=11.88
```

Use `zynqmp-zcu102-rev10-ad9082-204c-txmode22-rxmode23.dts` for subclass 0 and `zynqmp-zcu102-rev10-ad9082-204c-txmode22-rxmode23-sc1.dts` for subclass 1.

Corresponding device trees:

- [zynqmp-zcu102-rev10-ad9082-204c-txmode22-rxmode23.dts](https://github.com/analogdevicesinc/linux/blob/main/arch/arm64/boot/dts/xilinx/zynqmp-zcu102-rev10-ad9082-204c-txmode22-rxmode23.dts)
- [zynqmp-zcu102-rev10-ad9082-204c-txmode22-rxmode23-sc1.dts](https://github.com/analogdevicesinc/linux/blob/main/arch/arm64/boot/dts/xilinx/zynqmp-zcu102-rev10-ad9082-204c-txmode22-rxmode23-sc1.dts)

#### AD9082 dual link, JESD204C, TX mode 22, RX mode 23, subclass 0

```
make JESD_MODE=64B66B \
RX_LANE_RATE=11.88 \
TX_LANE_RATE=11.88 \
RX_JESD_M=2 \
RX_JESD_L=2 \
RX_JESD_S=4 \
RX_JESD_NP=12 \
RX_NUM_LINKS=2 \
TX_JESD_M=2 \
TX_JESD_L=2 \
TX_JESD_S=2 \
TX_JESD_NP=12 \
TX_NUM_LINKS=2 \
REF_CLK=360 \
LANE_RATE=11.88
```

Use `zynqmp-zcu102-rev10-ad9082-204c-txmode22-rxmode23-dual-multi-top.dts` for the multi-top JESD204 topology.

Corresponding device trees:

- [zynqmp-zcu102-rev10-ad9082-204c-txmode22-rxmode23-dual.dts](https://github.com/analogdevicesinc/linux/blob/main/arch/arm64/boot/dts/xilinx/zynqmp-zcu102-rev10-ad9082-204c-txmode22-rxmode23-dual.dts)
- [zynqmp-zcu102-rev10-ad9082-204c-txmode22-rxmode23-dual-multi-top.dts](https://github.com/analogdevicesinc/linux/blob/main/arch/arm64/boot/dts/xilinx/zynqmp-zcu102-rev10-ad9082-204c-txmode22-rxmode23-dual-multi-top.dts)

#### AD9082, JESD204C, TX mode 36, RX mode 28, subclass 1

```
make JESD_MODE=64B66B \
RX_LANE_RATE=11.88 \
TX_LANE_RATE=11.88 \
RX_JESD_M=2 \
RX_JESD_S=8 \
RX_JESD_NP=12 \
TX_JESD_M=2 \
TX_JESD_S=8 \
TX_JESD_NP=12 \
REF_CLK=180 \
LANE_RATE=11.88
```

Corresponding device tree: [zynqmp-zcu102-rev10-ad9082-204c-txmode36-rxmode28.dts](https://github.com/analogdevicesinc/linux/blob/main/arch/arm64/boot/dts/xilinx/zynqmp-zcu102-rev10-ad9082-204c-txmode36-rxmode28.dts)

#### AD9082, JESD204C, TX mode 36, RX mode 28, subclass 1, TPL width 6 octets

```
make JESD_MODE=64B66B \
RX_LANE_RATE=11.88 \
TX_LANE_RATE=11.88 \
RX_JESD_M=2 \
RX_JESD_S=8 \
RX_JESD_NP=12 \
RX_TPL_WIDTH=6 \
TX_JESD_M=2 \
TX_JESD_S=8 \
TX_JESD_NP=12 \
TX_TPL_WIDTH=6 \
REF_CLK=180 \
LANE_RATE=11.88
```

Corresponding device tree: [zynqmp-zcu102-rev10-ad9082-204c-txmode36-rxmode28-tplw6.dts](https://github.com/analogdevicesinc/linux/blob/main/arch/arm64/boot/dts/xilinx/zynqmp-zcu102-rev10-ad9082-204c-txmode36-rxmode28-tplw6.dts)
