<!-- no_no_os -->

# AD9081-FMCA-EBZ/ZC706 HDL Project

- VADJ with which it was tested in hardware: 2.5V

## Building the project

The parameters configurable through the `make` command, can be found below, as well as in the **system_project.tcl** file; it contains the default configuration.

:warning: **When changing the default configuration, the timing_constr.xdc constraints should be updated as well!**

```
cd projects/ad9081_fmca_ebz/zc706
make
```

All of the RX/TX link modes can be found in the [AD9081 data sheet](https://www.analog.com/media/en/technical-documentation/user-guides/ad9081-ad9082-ug-1578.pdf). We offer support for only a few of them.

:warning: **Only JESD204B (8B10B) is supported for this carrier!**

### Overridable parameters

| Key               | Default | Values and description |
| ----------------- | ------- | --- |
| LANE_RATE         | 10      | XCVR lane rate [Gbps] |
| REF_CLK           | 250     | XCVR reference clock [MHz] |
| PLL_TYPE          | QPLL    | XCVR PLL: `CPLL` / `QPLL` |
| RX_LANE_RATE      | 10      | RX link lane rate [Gbps] (MxFE to FPGA) |
| TX_LANE_RATE      | 10      | TX link lane rate [Gbps] (FPGA to MxFE) |
| RX_JESD_M         | 8       | RX number of converters per link |
| RX_JESD_L         | 4       | RX number of lanes per link |
| RX_JESD_S         | 1       | RX number of samples per converter per frame |
| RX_JESD_NP        | 16      | RX number of bits per sample |
| RX_NUM_LINKS      | 1       | RX number of links, matches the number of MxFE devices |
| TX_JESD_M         | 8       | TX number of converters per link |
| TX_JESD_L         | 4       | TX number of lanes per link |
| TX_JESD_S         | 1       | TX number of samples per converter per frame |
| TX_JESD_NP        | 16      | TX number of bits per sample |
| TX_NUM_LINKS      | 1       | TX number of links, matches the number of MxFE devices |
| XCVR_RX_PLL_TYPE  | -       | Optional RX-only XCVR PLL override: `CPLL` / `QPLL0` / `QPLL1`; if not set, PLL_TYPE is used |
| XCVR_RX_LANE_RATE | -       | Optional RX-only XCVR lane rate override [Gbps]; if not set, LANE_RATE is used |
| XCVR_RX_REF_CLK   | -       | Optional RX-only XCVR reference clock override [MHz] (usually XCVR_RX_LANE_RATE/20 or XCVR_RX_LANE_RATE/40); if not set, REF_CLK is used |
| JESD_MODE         | 8B10B   | Link layer encoder mode: only `8B10B` (JESD204B) is supported on this carrier |

### Example configurations

#### [DEFAULT] JESD204B subclass 1, TX mode 9, RX mode 10

This specific command is equivalent to running `make` only:

```
make JESD_MODE=8B10B \
RX_LANE_RATE=10 \
TX_LANE_RATE=10 \
RX_JESD_M=8 \
RX_JESD_L=4 \
RX_JESD_S=1 \
RX_JESD_NP=16 \
RX_NUM_LINKS=1 \
TX_JESD_M=8 \
TX_JESD_L=4 \
TX_JESD_S=1 \
TX_JESD_NP=16 \
TX_NUM_LINKS=1 \
PLL_TYPE=QPLL \
REF_CLK=250 \
LANE_RATE=10
```

Corresponding device tree: [zynq-zc706-adv7511-ad9081.dts](https://github.com/analogdevicesinc/linux/blob/main/arch/arm/boot/dts/xilinx/zynq-zc706-adv7511-ad9081.dts)

#### JESD204B subclass 1, TX mode 4, RX mode 5

```
make JESD_MODE=8B10B \
RX_LANE_RATE=10 \
TX_LANE_RATE=10 \
RX_JESD_M=8 \
RX_JESD_L=2 \
RX_JESD_S=1 \
RX_JESD_NP=12 \
RX_NUM_LINKS=1 \
TX_JESD_M=8 \
TX_JESD_L=2 \
TX_JESD_S=1 \
TX_JESD_NP=12 \
TX_NUM_LINKS=1 \
PLL_TYPE=QPLL \
REF_CLK=250 \
LANE_RATE=10
```

Corresponding device tree: [zynq-zc706-adv7511-ad9081-np12.dts](https://github.com/analogdevicesinc/linux/blob/main/arch/arm/boot/dts/xilinx/zynq-zc706-adv7511-ad9081-np12.dts)
