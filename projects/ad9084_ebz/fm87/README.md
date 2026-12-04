<!-- no_dts, no_no_os -->

# AD9084-EBZ/FM87 HDL Project

- VADJ with which it was tested in hardware: 1.2V

## Building the project

The parameters configurable through the `make` command, can be found below, as well as in the **system_project.tcl** file; it contains the default configuration.

:warning: **When changing the default configuration, the system_constr.sdc constraints should be updated as well!**

```
cd projects/ad9084_ebz/fm87
make
```

All of the RX/TX link modes can be found in the [AD9084 data sheet](https://www.analog.com/media/en/technical-documentation/user-guides/eval-ad9084-ad9088-ug-2326.pdf). We offer support for only a few of them.

### Overridable parameters

| Key               | Default | Values and description |
| ----------------- | ------- | --- |
| JESD_MODE         | 64B66B  | Link layer encoder mode: `8B10B` (JESD204B) / `64B66B` (JESD204C) |
| REF_CLK_RATE      | 312.5   | Reference clock frequency [MHz]; lane rate / 66 for JESD204C, lane rate / 40 for JESD204B |
| DEVICE_CLK_RATE   | 312.5   | Device clock frequency [MHz], usually equal to REF_CLK_RATE, but it can vary based on the JESD configuration |
| RX_LANE_RATE      | 20.625  | RX link lane rate [Gbps] (Apollo to FPGA) |
| TX_LANE_RATE      | 20.625  | TX link lane rate [Gbps] (FPGA to Apollo) |
| RX_JESD_M         | 4       | RX number of converters per link |
| RX_JESD_L         | 8       | RX number of lanes per link |
| RX_JESD_S         | 1       | RX number of samples per converter per frame |
| RX_JESD_NP        | 16      | RX number of bits per sample |
| RX_NUM_LINKS      | 2       | RX number of links (only when ASYMMETRIC_A_B_MODE=0) |
| TX_JESD_M         | 4       | TX number of converters per link |
| TX_JESD_L         | 8       | TX number of lanes per link |
| TX_JESD_S         | 1       | TX number of samples per converter per frame |
| TX_JESD_NP        | 16      | TX number of bits per sample |
| TX_NUM_LINKS      | 2       | TX number of links (only when ASYMMETRIC_A_B_MODE=0) |
| RX_KS_PER_CHANNEL | 16      | RX number of samples stored in internal buffers, in kilosamples per converter (M) |
| TX_KS_PER_CHANNEL | 16      | TX number of samples stored in internal buffers, in kilosamples per converter (M) |

### Example configurations

#### [DEFAULT] JESD204C, 20.625 Gbps lane rate

This specific command is equivalent to running `make` only:

```
make JESD_MODE=64B66B \
REF_CLK_RATE=312.5 \
DEVICE_CLK_RATE=312.5 \
RX_LANE_RATE=20.625 \
TX_LANE_RATE=20.625 \
RX_JESD_M=4 \
RX_JESD_L=8 \
RX_JESD_S=1 \
RX_JESD_NP=16 \
RX_NUM_LINKS=2 \
TX_JESD_M=4 \
TX_JESD_L=8 \
TX_JESD_S=1 \
TX_JESD_NP=16 \
TX_NUM_LINKS=2 \
RX_KS_PER_CHANNEL=16 \
TX_KS_PER_CHANNEL=16
```
