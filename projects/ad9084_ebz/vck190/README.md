<!-- no_dts, no_no_os -->

# AD9084-EBZ/VCK190 HDL Project

- VADJ with which it was tested in hardware: 1.5V

## Building the project

The parameters configurable through the `make` command, can be found below, as well as in the **system_project.tcl** file; it contains the default configuration.

```
cd projects/ad9084_ebz/vck190
make
```

All of the RX/TX link modes can be found in the [AD9084 data sheet](https://www.analog.com/media/en/technical-documentation/user-guides/eval-ad9084-ad9088-ug-2326.pdf). We offer support for only a few of them.

### Overridable parameters

| Key                 | Default | Values and description |
| ------------------- | ------- | --- |
| JESD_MODE           | 64B66B  | Link layer encoder mode: `8B10B` (JESD204B) / `64B66B` (JESD204C) |
| REF_CLK_RATE        | 312.5   | Reference clock frequency [MHz]; lane rate / 66 for JESD204C, lane rate / 40 for JESD204B |
| HSCI_ENABLE         | 1       | `1` adds and enables the HSCI core, `0` disabled |
| AION_ENABLE         | 0       | `1` adds and enables the AION core (the ADF4030 then sources SYSREF and drives the trigger pins), `0` disabled |
| SIDE_B_ONLY         | 0       | `1` uses only the B side of the Apollo device (maximum 8 lanes instead of 4), `0` uses both sides |
| RX_LANE_RATE        | 20.625  | RX link lane rate [Gbps] (Apollo to FPGA) |
| TX_LANE_RATE        | 20.625  | TX link lane rate [Gbps] (FPGA to Apollo) |
| RX_JESD_M           | 4       | RX number of converters per link |
| RX_JESD_L           | 4       | RX number of lanes per link |
| RX_JESD_S           | 1       | RX number of samples per converter per frame |
| RX_JESD_NP          | 16      | RX number of bits per sample |
| RX_NUM_LINKS        | 2       | RX number of links (only when ASYMMETRIC_A_B_MODE=0) |
| TX_JESD_M           | 4       | TX number of converters per link |
| TX_JESD_L           | 4       | TX number of lanes per link |
| TX_JESD_S           | 1       | TX number of samples per converter per frame |
| TX_JESD_NP          | 16      | TX number of bits per sample |
| TX_NUM_LINKS        | 2       | TX number of links (only when ASYMMETRIC_A_B_MODE=0) |
| RX_KS_PER_CHANNEL   | 64      | RX number of samples stored in internal buffers, in kilosamples per converter (M) |
| TX_KS_PER_CHANNEL   | 64      | TX number of samples stored in internal buffers, in kilosamples per converter (M) |
| ASYMMETRIC_A_B_MODE | 0       | `1` gives each Apollo side its own JESD link, `0` symmetric |
| RX_B_LANE_RATE      | 20.625  | RX (B side) link lane rate [Gbps] (Apollo to FPGA) |
| TX_B_LANE_RATE      | 20.625  | TX (B side) link lane rate [Gbps] (FPGA to Apollo) |
| RX_B_JESD_M         | 4       | RX (B side) number of converters per link |
| RX_B_JESD_L         | 4       | RX (B side) number of lanes per link |
| RX_B_JESD_S         | 1       | RX (B side) number of samples per converter per frame |
| RX_B_JESD_NP        | 16      | RX (B side) number of bits per sample |
| TX_B_JESD_M         | 4       | TX (B side) number of converters per link |
| TX_B_JESD_L         | 4       | TX (B side) number of lanes per link |
| TX_B_JESD_S         | 1       | TX (B side) number of samples per converter per frame |
| TX_B_JESD_NP        | 16      | TX (B side) number of bits per sample |
| RX_B_KS_PER_CHANNEL | 64      | RX (B side) number of samples stored in internal buffers, in kilosamples per converter (M) |
| TX_B_KS_PER_CHANNEL | 64      | TX (B side) number of samples stored in internal buffers, in kilosamples per converter (M) |
| FSRC_ENABLE         | 0       | `1` inserts fractional sample rate conversion in both directions (RX deletes the samples Apollo marked invalid and compacts what is left, TX leaves holes where Apollo will not read), `0` disabled |
| FSRC_ACCUM_WIDTH    | 56      | Width of the FSRC rate accumulator (sets the granularity of the achievable ratio) |

### Example configurations

#### [DEFAULT] JESD204C, 20.625 Gbps lane rate

This specific command is equivalent to running `make` only:

```
make JESD_MODE=64B66B \
REF_CLK_RATE=312.5 \
HSCI_ENABLE=1 \
AION_ENABLE=0 \
SIDE_B_ONLY=0 \
RX_LANE_RATE=20.625 \
TX_LANE_RATE=20.625 \
RX_JESD_M=4 \
RX_JESD_L=4 \
RX_JESD_S=1 \
RX_JESD_NP=16 \
RX_NUM_LINKS=2 \
TX_JESD_M=4 \
TX_JESD_L=4 \
TX_JESD_S=1 \
TX_JESD_NP=16 \
TX_NUM_LINKS=2 \
RX_KS_PER_CHANNEL=64 \
TX_KS_PER_CHANNEL=64 \
ASYMMETRIC_A_B_MODE=0 \
FSRC_ENABLE=0 \
FSRC_ACCUM_WIDTH=56
```
