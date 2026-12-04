<!-- no_dts, no_no_os -->

# AD9081-FMCA-EBZ/FM87 HDL Project

- VADJ with which it was tested in hardware: 1.2V

## Building the project

The parameters configurable through the `make` command, can be found below, as well as in the **system_project.tcl** file; it contains the default configuration.

:warning: **When changing the default configuration, the system_constr.sdc constraints should be updated as well!**

```
cd projects/ad9081_fmca_ebz/fm87
make
```

All of the RX/TX link modes can be found in the [AD9081 data sheet](https://www.analog.com/media/en/technical-documentation/user-guides/ad9081-ad9082-ug-1578.pdf). We offer support for only a few of them.

### Overridable parameters

| Key               | Default | Values and description |
| ----------------- | ------- | --- |
| JESD_MODE         | 64B66B  | Link layer encoder mode: `8B10B` (JESD204B, uses Intel IP with a custom gearbox as Physical layer) / `64B66B` (JESD204C, uses Intel IP as Physical layer) |
| RX_LANE_RATE      | 24.75   | RX link lane rate [Gbps] (MxFE to FPGA) |
| TX_LANE_RATE      | 24.75   | TX link lane rate [Gbps] (FPGA to MxFE) |
| REF_CLK_RATE      | 375     | Reference clock frequency [MHz]; lane rate / 66 for JESD204C, lane rate / 40 for JESD204B |
| DEVICE_CLK_RATE   | 375     | Device clock frequency [MHz], usually equal to REF_CLK_RATE |
| RX_JESD_M         | 8       | RX number of converters per link |
| RX_JESD_L         | 8       | RX number of lanes per link |
| RX_JESD_S         | 1       | RX number of samples per converter per frame |
| RX_JESD_NP        | 16      | RX number of bits per sample, only 16 is supported |
| RX_NUM_LINKS      | 1       | RX number of links, matches the number of MxFE devices |
| TX_JESD_M         | 8       | TX number of converters per link |
| TX_JESD_L         | 8       | TX number of lanes per link |
| TX_JESD_S         | 1       | TX number of samples per converter per frame |
| TX_JESD_NP        | 16      | TX number of bits per sample, only 16 is supported |
| TX_NUM_LINKS      | 1       | TX number of links, matches the number of MxFE devices |
| RX_KS_PER_CHANNEL | 16      | RX number of samples stored in internal buffers, in kilosamples per converter (M), for each channel in a block RAM, for a contiguous capture |
| TX_KS_PER_CHANNEL | 16      | TX number of samples stored in internal buffers, in kilosamples per converter (M), for each channel in a block RAM, for a contiguous capture |

### Example configurations

#### [DEFAULT] Default configuration

This specific command is equivalent to running `make` only:

```
make JESD_MODE=64B66B \
RX_LANE_RATE=24.75 \
TX_LANE_RATE=24.75 \
REF_CLK_RATE=375 \
DEVICE_CLK_RATE=375 \
RX_JESD_M=8 \
RX_JESD_L=8 \
RX_JESD_S=1 \
RX_JESD_NP=16 \
RX_NUM_LINKS=1 \
TX_JESD_M=8 \
TX_JESD_L=8 \
TX_JESD_S=1 \
TX_JESD_NP=16 \
TX_NUM_LINKS=1 \
RX_KS_PER_CHANNEL=16 \
TX_KS_PER_CHANNEL=16
```
