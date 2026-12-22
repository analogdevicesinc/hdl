<!-- no_dts, no_no_os -->

# ETHERNET/FM87 HDL Project

Corundum NIC with one 10, 25, 40 or 100GbE port, with PTP (IEEE 1588
two-step) at 10/25/100G, on the Agilex 7 FPGA I-Series Transceiver-SoC
Development Kit (4x F-Tile, DK-SI-AGI027FA, device AGIB027R31B1E1V). The
MAC/PCS is the F-tile Ethernet hard IP (`eth_f`, 10GE-1, 25GE-1, 40GE-4 or
100GE-4, PTP Advanced accuracy where PTP is on) on QSFP-DD 0, lane 0
(lanes 0-3 at 40G and 100G). The design uses two library IPs:
`corundum_core` (`library/corundum/corundum_core`, the Corundum core, `BOARD`
`fm87`) and `ethernet_fm87` (`library/corundum/ethernet/fm87`, the glue to the
`eth_f` MAC), joined in `library/corundum/scripts/corundum_fm87_qsys.tcl`.

## Building the project

The Corundum sources are expected in a checkout next to this repository,
at commit `37f2607`, with `patch_dma_if_axi_rd_quartus.patch`,
`patch_ptp_td_leaf.patch` and `patch_tx_scheduler_rr.patch` from
`library/corundum` applied (see `library/corundum/Readme.md`):

```
hdl/../> git clone https://github.com/ucsdsysnet/corundum.git
corundum/> git checkout 37f2607
corundum/> git apply ../hdl/library/corundum/patch_dma_if_axi_rd_quartus.patch
corundum/> git apply ../hdl/library/corundum/patch_ptp_td_leaf.patch
corundum/> git apply ../hdl/library/corundum/patch_tx_scheduler_rr.patch
```

Quartus Prime Pro 26.1.0 is required.

```
cd projects/ethernet/fm87
make
```

The overwritable parameters from the environment are:

- ETH_RATE: line rate in Gb/s, `10` (default), `25`, `40` or `100`. Selects
  the `eth_f` variant (10GE-1, 25GE-1, 40GE-4 4x10.3125G NRZ, 100GE-4 4x25G
  NRZ), the MAC datapath width (64 bits; 128 bits at 312.5 MHz at 40G; 512
  bits at 100G) and the Corundum FIFO/RAM sizes.
- ETH_FEC: `0` (none) or `528` (RS(528,514) FEC). Default `0` at 10G and
  40G (neither has RS-FEC; only `0` is accepted) and `528` at 25G/100G, as
  25GBASE-SR/CR and 100GBASE-SR4/CR4 expect. It must match the link partner.
- ETH_PTP: `1` (default at 10/25/100G) for two-step PTP, `0` for none. 40G
  accepts only `0`: the F-tile Ethernet IP has no IEEE 1588 at 40GE-4.

The parameters are not make dependencies: run `make clean` before building
another ETH_RATE, ETH_FEC or ETH_PTP in the same directory.

### Example configurations

#### Default configuration

10GbE with PTP, equivalent to running `make` only:

```
make ETH_RATE=10 ETH_FEC=0 ETH_PTP=1
```

#### 100GbE with RS-FEC and PTP

```
make ETH_RATE=100
```

#### 40GbE

```
make ETH_RATE=40
```
