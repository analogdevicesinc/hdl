<!-- no_no_os -->

# AD9081-FMCA-EBZ/A10SOC HDL Project

- VADJ with which it was tested in hardware: 1.8V

## Building the project

The parameters configurable through the `make` command, can be found below, as well as in the **system_project.tcl** file; it contains the default configuration.

:warning: **When changing the default configuration, the system_constr.sdc constraints should be updated as well!**

```
cd projects/ad9081_fmca_ebz/a10soc
make
```

All of the RX/TX link modes can be found in the [AD9081 data sheet](https://www.analog.com/media/en/technical-documentation/user-guides/ad9081-ad9082-ug-1578.pdf). We offer support for only a few of them.

:warning: **Only JESD204B (8B10B) is supported for this carrier!**

### Overridable parameters

| Key               | Default | Values and description |
| ----------------- | ------- | --- |
| RX_LANE_RATE      | 10      | RX link lane rate [Gbps] (MxFE to FPGA) |
| TX_LANE_RATE      | 10      | TX link lane rate [Gbps] (FPGA to MxFE) |
| REF_CLK_RATE      | 250     | Reference clock frequency [MHz]; lane rate / 66 for JESD204C, lane rate / 40 for JESD204B |
| DEVICE_CLK_RATE   | 250     | Device clock frequency [MHz], usually equal to REF_CLK_RATE |
| RX_JESD_M         | 8       | RX number of converters per link |
| RX_JESD_L         | 4       | RX number of lanes per link |
| RX_JESD_S         | 1       | RX number of samples per converter per frame |
| RX_JESD_NP        | 16      | RX number of bits per sample, only 16 is supported |
| RX_NUM_LINKS      | 1       | RX number of links, matches the number of MxFE devices |
| TX_JESD_M         | 8       | TX number of converters per link |
| TX_JESD_L         | 4       | TX number of lanes per link |
| TX_JESD_S         | 1       | TX number of samples per converter per frame |
| TX_JESD_NP        | 16      | TX number of bits per sample, only 16 is supported |
| TX_NUM_LINKS      | 1       | TX number of links, matches the number of MxFE devices |
| RX_KS_PER_CHANNEL | 16      | RX number of samples stored in internal buffers, in kilosamples per converter (M), for each channel in a block RAM, for a contiguous capture |
| TX_KS_PER_CHANNEL | 16      | TX number of samples stored in internal buffers, in kilosamples per converter (M), for each channel in a block RAM, for a contiguous capture |

### Example configurations

#### [DEFAULT] JESD204B subclass 1, TX mode 9, RX mode 10

This specific command is equivalent to running `make` only:

```
make RX_LANE_RATE=10 \
TX_LANE_RATE=10 \
REF_CLK_RATE=250 \
DEVICE_CLK_RATE=250 \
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
RX_KS_PER_CHANNEL=16 \
TX_KS_PER_CHANNEL=16
```

Corresponding device tree: [socfpga_arria10_socdk_ad9081.dts](https://github.com/analogdevicesinc/linux/blob/main/arch/arm/boot/dts/intel/socfpga/socfpga_arria10_socdk_ad9081.dts)

#### JESD204B subclass 1, TX mode 4, RX mode 5, L=2, NP=12

```
make RX_LANE_RATE=10 \
TX_LANE_RATE=10 \
REF_CLK_RATE=250 \
DEVICE_CLK_RATE=250 \
RX_JESD_M=8 \
RX_JESD_L=2 \
RX_JESD_S=1 \
RX_JESD_NP=12 \
RX_NUM_LINKS=1 \
TX_JESD_M=8 \
TX_JESD_L=2 \
TX_JESD_S=1 \
TX_JESD_NP=12 \
TX_NUM_LINKS=1
```

Corresponding device tree: [socfpga_arria10_socdk_ad9081_np12.dts](https://github.com/analogdevicesinc/linux/blob/main/arch/arm/boot/dts/intel/socfpga/socfpga_arria10_socdk_ad9081_np12.dts)
