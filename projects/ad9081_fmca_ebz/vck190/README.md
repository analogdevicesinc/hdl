<!-- no_no_os -->

# AD9081-FMCA-EBZ/VCK190 HDL Project

- VADJ with which it was tested in hardware: 1.5V

## Building the project

The parameters configurable through the `make` command, can be found below, as well as in the **system_project.tcl** file; it contains the default configuration.

:warning: **When changing the default configuration, the timing_constr.xdc constraints should be updated as well!**

```
cd projects/ad9081_fmca_ebz/vck190
make
```

All of the RX/TX link modes can be found in the [AD9081 data sheet](https://www.analog.com/media/en/technical-documentation/user-guides/ad9081-ad9082-ug-1578.pdf). We offer support for only a few of them.

### Overridable parameters

| Key               | Default | Values and description |
| ----------------- | ------- | --- |
| JESD_MODE         | 64B66B  | Link layer encoder mode: `8B10B` (JESD204B) / `64B66B` (JESD204C) |
| RX_LANE_RATE      | 24.75   | RX link lane rate [Gbps] (MxFE to FPGA) |
| TX_LANE_RATE      | 24.75   | TX link lane rate [Gbps] (FPGA to MxFE) |
| REF_CLK_RATE      | 375     | Reference clock frequency [MHz]; lane rate / 66 for JESD204C, lane rate / 40 for JESD204B |
| RX_JESD_M         | 8       | RX number of converters per link |
| RX_JESD_L         | 8       | RX number of lanes per link |
| RX_JESD_S         | 2       | RX number of samples per converter per frame |
| RX_JESD_NP        | 12      | RX number of bits per sample |
| RX_NUM_LINKS      | 1       | RX number of links, matches the number of MxFE devices |
| TX_JESD_M         | 8       | TX number of converters per link |
| TX_JESD_L         | 8       | TX number of lanes per link |
| TX_JESD_S         | 2       | TX number of samples per converter per frame |
| TX_JESD_NP        | 12      | TX number of bits per sample |
| TX_NUM_LINKS      | 1       | TX number of links, matches the number of MxFE devices |
| RX_KS_PER_CHANNEL | 64      | RX number of samples stored in internal buffers, in kilosamples per converter (M), for each channel in a block RAM, for a contiguous capture |
| TX_KS_PER_CHANNEL | 64      | TX number of samples stored in internal buffers, in kilosamples per converter (M), for each channel in a block RAM, for a contiguous capture |

### Example configurations

#### [DEFAULT] JESD204C subclass 1, TX mode 24, RX mode 26

This specific command is equivalent to running `make` only:

```
make JESD_MODE=64B66B \
RX_LANE_RATE=24.75 \
TX_LANE_RATE=24.75 \
REF_CLK_RATE=375 \
RX_JESD_M=8 \
RX_JESD_L=8 \
RX_JESD_S=2 \
RX_JESD_NP=12 \
RX_NUM_LINKS=1 \
TX_JESD_M=8 \
TX_JESD_L=8 \
TX_JESD_S=2 \
TX_JESD_NP=12 \
TX_NUM_LINKS=1 \
RX_KS_PER_CHANNEL=64 \
TX_KS_PER_CHANNEL=64
```

Corresponding device tree: [versal-vck190-reva-ad9081.dts](https://github.com/analogdevicesinc/linux/blob/main/arch/arm64/boot/dts/xilinx/versal-vck190-reva-ad9081.dts)

#### JESD204C subclass 0, TX mode 22, RX mode 23

```
make JESD_MODE=64B66B \
RX_LANE_RATE=11.88 \
TX_LANE_RATE=11.88 \
REF_CLK_RATE=180 \
RX_JESD_M=2 \
RX_JESD_L=2 \
RX_JESD_S=2 \
RX_JESD_NP=12 \
RX_NUM_LINKS=1 \
TX_JESD_M=2 \
TX_JESD_L=2 \
TX_JESD_S=2 \
TX_JESD_NP=12 \
TX_NUM_LINKS=1
```

Corresponding device tree: [versal-vck190-reva-ad9081-204c-txmode22-rxmode23.dts](https://github.com/analogdevicesinc/linux/blob/main/arch/arm64/boot/dts/xilinx/versal-vck190-reva-ad9081-204c-txmode22-rxmode23.dts)

#### JESD204C subclass 0, TX mode 23, RX mode 25

```
make JESD_MODE=64B66B \
RX_LANE_RATE=24.75 \
TX_LANE_RATE=24.75 \
REF_CLK_RATE=375 \
RX_JESD_M=4 \
RX_JESD_L=4 \
RX_JESD_S=2 \
RX_JESD_NP=12 \
RX_NUM_LINKS=1 \
TX_JESD_M=4 \
TX_JESD_L=4 \
TX_JESD_S=2 \
TX_JESD_NP=12 \
TX_NUM_LINKS=1
```

Corresponding device tree: [versal-vck190-reva-ad9081-204c-txmode23-rxmode25.dts](https://github.com/analogdevicesinc/linux/blob/main/arch/arm64/boot/dts/xilinx/versal-vck190-reva-ad9081-204c-txmode23-rxmode25.dts)
