<!-- no_build_example, no_dts, no_no_os -->

# AD9084-EBZ/FM87 HDL Project

- VADJ with which it was tested in hardware: 1.2V

## Building the project

The parameters configurable through the `make` command, can be found below, as well as in the **system_project.tcl** file; it contains the default configuration.

:warning: **When changing the default configuration, the system_constr.sdc constraints should be updated as well!**

```
cd projects/ad9084_ebz/fm87
make
```

All of the RX/TX link modes can be found in the [AD9084 data sheet](https://www.analog.com/media/en/technical-documentation/user-guides/eval-ad9084-ug-2326.pdf). We offer support for only a few of them.

The overwritable parameters from the environment are:

- JESD_MODE : Used link layer encoder mode
  - 64B66B - 64b66b link layer defined in JESD 204C
  - 8B10B  - 8b10b link layer defined in JESD 204B
-
- REF_CLK_RATE : Reference clock frequency in MHz, should be Lane Rate / 66 for JESD204C or Lane Rate / 40 for JESD204B
- DEVICE_CLK_RATE : Device clock frequency in MHz, usually the same as REF_CLK_RATE but it can vary based on the JESD configuration
- ENABLE_HSCI : If set, adds and enables the HSCI core in the design
- RX_LANE_RATE :  Lane rate of the Rx link ( Apollo to FPGA )
- TX_LANE_RATE :  Lane rate of the Tx link ( FPGA to Apollo )
- [RX/TX]_JESD_M : Number of converters per link
- [RX/TX]_JESD_L : Number of lanes per link
- [RX/TX]_JESD_NP : Number of bits per sample
- [RX/TX]_NUM_LINKS : Number of links - only when ASYMMETRIC_A_B_MODE = 0
- [RX/TX]_KS_PER_CHANNEL: Number of samples stored in internal buffers in kilosamples per converter (M)
- AION_ENABLE : If set, adds the AION core (axi_adf4030, at 0x800F0000 on the HPS-to-FPGA bridge). It captures the ADF4030 BSYNC on sysref_in (FMC LA33), takes the trigger from trig_in (FMC LA01_N, J3 on the AD9084-FMCA) and drives the Apollo TRIG pins
- MCS_ENABLE : Multi-chip sync, requires AION_ENABLE=1. A fifth AION channel starts the RX and TX TPLs, and SYSREF is regenerated from the BSYNC counter

For multi-chip sync, build with:

```
make AION_ENABLE=1 MCS_ENABLE=1
```
