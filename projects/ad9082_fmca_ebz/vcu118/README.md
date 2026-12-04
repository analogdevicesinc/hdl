<!-- no_no_os -->

# AD9082-FMCA-EBZ/VCU118 HDL Project

- VADJ with which it was tested in hardware: 1.8V

## Building the project

The parameters configurable through the `make` command, can be found below, as well as in the **system_project.tcl** file; it contains the default configuration.

:warning: **When changing the default configuration, the ../../ad9081_fmca_ebz/vcu118/timing_constr.xdc constraints should be updated as well!**

```
cd projects/ad9082_fmca_ebz/vcu118
make
```

All of the RX/TX link modes can be found in the [AD9082 data sheet](https://www.analog.com/media/en/technical-documentation/user-guides/ad9081-ad9082-ug-1578.pdf). We offer support for only a few of them.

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
| TX_JESD_M         | 4       | TX number of converters per link |
| TX_JESD_L         | 8       | TX number of lanes per link |
| TX_JESD_S         | 1       | TX number of samples per converter per frame |
| TX_JESD_NP        | 16      | TX number of bits per sample |
| TX_NUM_LINKS      | 1       | TX number of links, matches the number of MxFE devices |
| RX_KS_PER_CHANNEL | 64      | RX number of samples stored in internal buffers, in kilosamples per converter (M), for each channel in a block RAM, for a contiguous capture |
| TX_KS_PER_CHANNEL | 64      | TX number of samples stored in internal buffers, in kilosamples per converter (M), for each channel in a block RAM, for a contiguous capture |
| CORUNDUM          | 0       | `0` disabled, `1` includes and enables the Corundum Network Stack |
| XCVR_RX_PLL_TYPE  | -       | Optional RX-only XCVR PLL override: `CPLL` / `QPLL0` / `QPLL1`; if not set, PLL_TYPE is used |
| XCVR_RX_LANE_RATE | -       | Optional RX-only XCVR lane rate override [Gbps]; if not set, LANE_RATE is used |
| XCVR_RX_REF_CLK   | -       | Optional RX-only XCVR reference clock override [MHz] (usually XCVR_RX_LANE_RATE/20 or XCVR_RX_LANE_RATE/40); if not set, REF_CLK is used |

### Example configurations

#### [DEFAULT] JESD204B subclass 1, TX mode 17, RX mode 18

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
RX_KS_PER_CHANNEL=64 \
TX_KS_PER_CHANNEL=64 \
PLL_TYPE=QPLL0 \
REF_CLK=750 \
LANE_RATE=15
```

Corresponding device tree: [vcu118_ad9082.dts](https://github.com/analogdevicesinc/linux/blob/main/arch/microblaze/boot/dts/vcu118_ad9082.dts)

#### JESD204B subclass 1, TX mode 17, RX mode 18 (default) with Corundum Network Stack

This specific command is equivalent to running `make CORUNDUM=1`:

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
RX_KS_PER_CHANNEL=64 \
TX_KS_PER_CHANNEL=64 \
CORUNDUM=1 \
PLL_TYPE=QPLL0 \
REF_CLK=750 \
LANE_RATE=15
```

#### JESD204C subclass 1, TX mode 18, RX mode 19

```
make JESD_MODE=64B66B \
RX_LANE_RATE=24.75 \
TX_LANE_RATE=24.75 \
RX_JESD_M=2 \
RX_JESD_L=8 \
RX_JESD_S=2 \
RX_JESD_NP=16 \
TX_JESD_M=2 \
TX_JESD_L=8 \
TX_JESD_S=2 \
TX_JESD_NP=16 \
PLL_TYPE=QPLL0 \
REF_CLK=375 \
LANE_RATE=24.75
```

Corresponding device tree: [vcu118_ad9082_204c_txmode_18_rxmode_19_lr_24_75Gbps.dts](https://github.com/analogdevicesinc/linux/blob/main/arch/microblaze/boot/dts/vcu118_ad9082_204c_txmode_18_rxmode_19_lr_24_75Gbps.dts)

#### JESD204C subclass 1, TX mode 11, RX mode 4

```
make JESD_MODE=64B66B \
RX_LANE_RATE=16.22016 \
TX_LANE_RATE=16.22016 \
RX_JESD_M=8 \
RX_JESD_L=2 \
TX_JESD_M=16 \
TX_JESD_L=4 \
PLL_TYPE=QPLL0 \
REF_CLK=245.76 \
LANE_RATE=16.22016
```
