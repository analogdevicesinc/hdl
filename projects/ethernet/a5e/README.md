<!-- no_dts, no_no_os -->

# ETHERNET/A5E HDL Project

Corundum NIC with one 10GbE port and 2-step IEEE 1588 PTP, on the GTS
Ethernet Hard IP, for the engineering-sample Agilex 5 E-Series 065B Premium
Development Kit (`A5ED065BB32AE6SR0`, the `projects/common/a5e` carrier).
Device Group B supports 10GE-1 only (GTS Ethernet Hard IP UG 817676,
Table 9). The design uses two library IPs: `corundum_core`
(`library/corundum/corundum_core`, the Corundum core, `BOARD` `a5e`) and
`ethernet_a5e` (`library/corundum/ethernet/a5e`, the glue to the GTS MAC),
joined in `library/corundum/scripts/corundum_a5e_qsys.tcl`.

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
cd projects/ethernet/a5e
make
```

The overwritable parameter from the environment is:

- ETH_PTP: `1` (default) for two-step PTP, `0` for none. A build without PTP
  has no PTP timestamping: `ethtool -T` shows no hardware timestamps, though
  the PTP hardware clock is still there. Leave the `gts-eth` region out of
  the device tree.

The parameter is not a make dependency: run `make clean` before building the
other ETH_PTP in the same directory.

### Example configurations

#### Default configuration

10GbE with PTP, equivalent to running `make` only:

```
make ETH_PTP=1
```

#### Without PTP

```
make ETH_PTP=0
```
