<!-- no_no_os -->

# AD-QUADMXFE1-EBZ/VCU118 HDL Project

- VADJ with which it was tested in hardware: 1.8V

## Building the project

The parameters configurable through the `make` command, can be found below, as well as in the **system_project.tcl** file; it contains the default configuration.

:warning: **When changing the default configuration, the timing_constr.xdc constraints should be updated as well!**

```
cd projects/ad_quadmxfe1_ebz/vcu118
make
```

All of the RX/TX link modes can be found in the [AD9081 data sheet](https://www.analog.com/media/en/technical-documentation/user-guides/ad9081-ad9082-ug-1578.pdf). We offer support for only a few of them.

:warning: [RX/TX]_LANE_RATE, [RX/TX]_PLL_SEL, REF_CLK_RATE are used only in 64B66B mode!

### Overridable parameters

| Key                 | Default | Values and description |
| ------------------- | ------- | --- |
| JESD_MODE           | 64B66B  | Link layer encoder mode: `8B10B` (JESD204B, ADI IP as Physical layer) / `64B66B` (JESD204C, Xilinx IP as Physical layer) |
| RX_LANE_RATE        | 16.5    | RX link lane rate [Gbps] (MxFE to FPGA) |
| TX_LANE_RATE        | 16.5    | TX link lane rate [Gbps] (FPGA to MxFE) |
| RX_PLL_SEL          | 2       | RX XCVR PLL, used only in 64B66B mode: `0` = CPLL (4–12.5 Gbps and integer sub-multiples), `1` = QPLL0 (19.6–32.75 Gbps and integer sub-multiples, e.g. 9.8–16.375), `2` = QPLL1 (16.0–26.0 Gbps and integer sub-multiples, e.g. 8.0–13.0); see [JESD204 PHY v4.0 PG198](https://docs.amd.com/v/u/en-US/pg198-jesd204-phy) and [UltraScale Architecture GTY Transceivers UG578](https://docs.amd.com/v/u/en-US/ug578-ultrascale-gty-transceivers) |
| TX_PLL_SEL          | 2       | TX XCVR PLL, used only in 64B66B mode: `0` = CPLL (4–12.5 Gbps and integer sub-multiples), `1` = QPLL0 (19.6–32.75 Gbps and integer sub-multiples, e.g. 9.8–16.375), `2` = QPLL1 (16.0–26.0 Gbps and integer sub-multiples, e.g. 8.0–13.0); see [JESD204 PHY v4.0 PG198](https://docs.amd.com/v/u/en-US/pg198-jesd204-phy) and [UltraScale Architecture GTY Transceivers UG578](https://docs.amd.com/v/u/en-US/ug578-ultrascale-gty-transceivers) |
| REF_CLK_RATE        | 250     | Reference clock frequency [MHz]; lane rate / 66 for JESD204C, lane rate / 40 for JESD204B |
| RX_JESD_M           | 8       | RX number of converters per link |
| RX_JESD_L           | 2       | RX number of lanes per link |
| RX_JESD_S           | 1       | RX number of samples per converter per frame |
| RX_JESD_NP          | 16      | RX number of bits per sample, only 16 is supported |
| RX_NUM_LINKS        | 4       | RX number of links, matches the number of MxFE devices |
| TX_JESD_M           | 16      | TX number of converters per link |
| TX_JESD_L           | 4       | TX number of lanes per link |
| TX_JESD_S           | 1       | TX number of samples per converter per frame |
| TX_JESD_NP          | 16      | TX number of bits per sample, only 16 is supported |
| TX_NUM_LINKS        | 4       | TX number of links, matches the number of MxFE devices |
| RX_KS_PER_CHANNEL   | 32      | RX number of samples stored in internal buffers, in kilosamples per converter (M), for each channel in a block RAM, for a contiguous capture |
| TX_KS_PER_CHANNEL   | 16      | TX number of samples loaded for each channel in a block RAM, in kilosamples per converter, for a contiguous cyclic streaming |
| DAC_TPL_XBAR_ENABLE | 0       | `1` enables the NxN crossbar at the DAC transport layer (N = number of channels), `0` disabled |

### Example configurations

#### [DEFAULT] AD9081, JESD204C subclass 1, TX mode 11, RX mode 4

This specific command is equivalent to running "make" only:

```
make JESD_MODE=64B66B \
RX_LANE_RATE=16.5 \
TX_LANE_RATE=16.5 \
RX_PLL_SEL=2 \
TX_PLL_SEL=2 \
REF_CLK_RATE=250 \
RX_JESD_M=8 \
RX_JESD_L=2 \
RX_JESD_S=1 \
RX_JESD_NP=16 \
RX_NUM_LINKS=4 \
TX_JESD_M=16 \
TX_JESD_L=4 \
TX_JESD_S=1 \
TX_JESD_NP=16 \
TX_NUM_LINKS=4 \
RX_KS_PER_CHANNEL=32 \
TX_KS_PER_CHANNEL=16
```

Corresponding device trees:

- [vcu118_quad_ad9081_204c_txmode_11_rxmode_4.dts](https://github.com/analogdevicesinc/linux/blob/main/arch/microblaze/boot/dts/vcu118_quad_ad9081_204c_txmode_11_rxmode_4.dts)
- for Quad MxFE rev. C: [vcu118_quad_ad9081_204c_txmode_11_rxmode_4_revc.dts](https://github.com/analogdevicesinc/linux/blob/main/arch/microblaze/boot/dts/vcu118_quad_ad9081_204c_txmode_11_rxmode_4_revc.dts)
- for direct 6 GHz: [vcu118_quad_ad9081_204c_txmode_11_rxmode_4_direct_6g.dts](https://github.com/analogdevicesinc/linux/blob/main/arch/microblaze/boot/dts/vcu118_quad_ad9081_204c_txmode_11_rxmode_4_direct_6g.dts)

#### AD9081, JESD204B subclass 1, TX mode 5, RX mode 6

- TX JESD204B lane rate = 5 Gbps
- RX JESD205B lane rate = 5 Gbps

```
make JESD_MODE=8B10B \
RX_JESD_M=4 \
RX_JESD_L=2 \
TX_JESD_M=4 \
TX_JESD_L=2
```

Corresponding device trees:

- [vcu118_quad_ad9081_204b_txmode_5_rxmode_6.dts](https://github.com/analogdevicesinc/linux/blob/main/arch/microblaze/boot/dts/vcu118_quad_ad9081_204b_txmode_5_rxmode_6.dts)
- for Quad MxFE rev. C: [vcu118_quad_ad9081_204b_txmode_5_rxmode_6_revc.dts](https://github.com/analogdevicesinc/linux/blob/main/arch/microblaze/boot/dts/vcu118_quad_ad9081_204b_txmode_5_rxmode_6_revc.dts)

#### AD9081, JESD204B subclass 1, TX mode 9, RX mode 10

- TX JESD204B lane rate = 10 Gbps
- RX JESD205B lane rate = 10 Gbps

```
make JESD_MODE=8B10B \
RX_JESD_L=4 \
RX_JESD_M=8 \
RX_JESD_NP=16 \
RX_NUM_LINKS=4 \
TX_JESD_L=4 \
TX_JESD_M=8 \
TX_JESD_NP=16 \
TX_NUM_LINKS=4
```

Corresponding device trees:

- [vcu118_quad_ad9081_204b_txmode_9_rxmode_10.dts](https://github.com/analogdevicesinc/linux/blob/main/arch/microblaze/boot/dts/vcu118_quad_ad9081_204b_txmode_9_rxmode_10.dts)
- for Quad MxFE rev. C: [vcu118_quad_ad9081_204b_txmode_9_rxmode_10_revc.dts](https://github.com/analogdevicesinc/linux/blob/main/arch/microblaze/boot/dts/vcu118_quad_ad9081_204b_txmode_9_rxmode_10_revc.dts)

#### AD9081, JESD204C subclass 1, TX mode 10, RX mode 11

```
make JESD_MODE=64B66B \
RX_LANE_RATE=16.5 \
TX_LANE_RATE=16.5 \
REF_CLK_RATE=250 \
RX_JESD_M=4 \
RX_JESD_L=4 \
RX_JESD_S=1 \
RX_JESD_NP=16 \
TX_JESD_M=4 \
TX_JESD_L=4 \
TX_JESD_S=1 \
TX_JESD_NP=16 \
RX_KS_PER_CHANNEL=64 \
TX_KS_PER_CHANNEL=16
```

Corresponding device trees:

- [vcu118_quad_ad9081_204c_txmode_10_rxmode_11.dts](https://github.com/analogdevicesinc/linux/blob/main/arch/microblaze/boot/dts/vcu118_quad_ad9081_204c_txmode_10_rxmode_11.dts)
- for Quad MxFE rev. C: [vcu118_quad_ad9081_204c_txmode_10_rxmode_11_revc.dts](https://github.com/analogdevicesinc/linux/blob/main/arch/microblaze/boot/dts/vcu118_quad_ad9081_204c_txmode_10_rxmode_11_revc.dts)


#### AD9081, JESD204C subclass 1, TX mode 29, RX mode 24

```
make JESD_MODE=64B66B \
RX_LANE_RATE=24.75 \
TX_LANE_RATE=24.75 \
RX_PLL_SEL=1 \
TX_PLL_SEL=1 \
REF_CLK_RATE=250 \
RX_JESD_M=8 \
RX_JESD_L=4 \
RX_JESD_S=1 \
RX_JESD_NP=12 \
TX_JESD_M=8 \
TX_JESD_L=4 \
TX_JESD_S=1 \
TX_JESD_NP=12 \
RX_KS_PER_CHANNEL=16 \
TX_KS_PER_CHANNEL=16
```

Corresponding device tree (for Quad MxFE rev. C): [vcu118_quad_ad9081_204c_txmode_29_rxmode_24_revc.dts](https://github.com/analogdevicesinc/linux/blob/main/arch/microblaze/boot/dts/vcu118_quad_ad9081_204c_txmode_29_rxmode_24_revc.dts)
