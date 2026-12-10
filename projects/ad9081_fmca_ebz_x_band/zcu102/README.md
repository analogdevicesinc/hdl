# AD9081-FMCA-EBZ-X-BAND/ZCU102 HDL Project

Corresponding No-OS project: [ad9081](https://github.com/analogdevicesinc/no-OS/tree/main/projects/ad9081)

- VADJ with which it was tested in hardware: 1.8V

## Building the project

The parameters configurable through the `make` command, can be found below, as well as in the **system_project.tcl** file; it contains the default configuration.

:warning: **When changing the default configuration, the ../../ad9081_fmca_ebz/zcu102/timing_constr.xdc constraints should be updated as well!**

```
cd projects/ad9081_fmca_ebz_x_band/zcu102
make
```

All of the RX/TX link modes can be found in the [AD9081 data sheet](https://www.analog.com/media/en/technical-documentation/user-guides/ad9081-ad9082-ug-1578.pdf). We offer support for only a few of them.

If other configurations are desired, then the parameters from the HDL project (see below) need to be changed, as well as the Linux/no-OS project configurations.

### Overridable parameters

| Key               | Default | Values and description |
| ----------------- | ------- | --- |
| LANE_RATE         | 10      | XCVR lane rate [Gbps] |
| REF_CLK           | 500     | XCVR reference clock [MHz] |
| PLL_TYPE          | QPLL0   | XCVR PLL: `CPLL` / `QPLL0` / `QPLL1` |
| JESD_MODE         | 8B10B   | Link layer encoder mode: `8B10B` (JESD204B, ADI IP as Physical layer) / `64B66B` (JESD204C, Xilinx IP as Physical layer) |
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
| RX_KS_PER_CHANNEL | 64      | RX number of samples stored in internal buffers, in kilosamples per converter; Data Offload IP depth capability |
| TX_KS_PER_CHANNEL | 64      | TX number of samples stored in internal buffers, in kilosamples per converter; Data Offload IP depth capability |
| TDD_SUPPORT       | 1       | `1` enables external synchronization through TDD (requires SHARED_DEVCLK=1), `0` disabled |
| SHARED_DEVCLK     | 1       | `1` if the device clock is shared among devices, `0` otherwise |
| TDD_CHANNEL_CNT   | 6       | Number of TDD output channels |
| TDD_SYNC_WIDTH    | 0       | Width of the TDD internal sync counter (axi_tdd SYNC_COUNT_WIDTH) |
| TDD_SYNC_INT      | 0       | `1` enables the internal TDD sync source, `0` disabled |
| TDD_SYNC_EXT      | 1       | `1` enables the external TDD sync input, `0` disabled |
| TDD_SYNC_EXT_CDC  | 1       | `1` adds the CDC circuitry for the external sync signal, `0` disabled |
| XCVR_RX_PLL_TYPE  | -       | Optional RX-only XCVR PLL override: `CPLL` / `QPLL0` / `QPLL1`; if not set, PLL_TYPE is used |
| XCVR_RX_LANE_RATE | -       | Optional RX-only XCVR lane rate override [Gbps]; if not set, LANE_RATE is used |
| XCVR_RX_REF_CLK   | -       | Optional RX-only XCVR reference clock override [MHz] (usually XCVR_RX_LANE_RATE/20 or XCVR_RX_LANE_RATE/40); if not set, REF_CLK is used |

### Example configurations

#### [DEFAULT] RX link mode 10, TX link mode 9, subclass 1 with TDD support

This specific command is equivalent to running `make` only:

```
make JESD_MODE=8B10B \
RX_LANE_RATE=10 \
TX_LANE_RATE=10 \
RX_JESD_M=8 \
RX_JESD_L=4 \
RX_JESD_S=1 \
TX_JESD_M=8 \
TX_JESD_L=4 \
TX_JESD_S=1 \
TDD_SUPPORT=1 \
SHARED_DEVCLK=1 \
TDD_CHANNEL_CNT=6 \
TDD_SYNC_WIDTH=0 \
TDD_SYNC_INT=0 \
TDD_SYNC_EXT=1 \
TDD_SYNC_EXT_CDC=1 \
PLL_TYPE=QPLL0 \
REF_CLK=500 \
LANE_RATE=10
```

Use `zynqmp-zcu102-rev10-stingray-vcxo100.dts` when using a VCXO of 100MHz.

Corresponding device trees:

- [zynqmp-zcu102-rev10-stingray.dts](https://github.com/analogdevicesinc/linux/blob/main/arch/arm64/boot/dts/xilinx/zynqmp-zcu102-rev10-stingray.dts)
- [zynqmp-zcu102-rev10-stingray-vcxo100.dts](https://github.com/analogdevicesinc/linux/blob/main/arch/arm64/boot/dts/xilinx/zynqmp-zcu102-rev10-stingray-vcxo100.dts)
