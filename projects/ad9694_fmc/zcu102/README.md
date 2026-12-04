<!-- no_no_os -->

# AD9694-FMC/ZCU102 HDL Project

- VADJ with which it was tested in hardware: 1.8V

## Building the project

The parameters configurable through the `make` command, can be found below, as well as in the **system_project.tcl** file; it contains the default configuration.

```
cd projects/ad9694_fmc/zcu102
make
```

All of the RX/TX link modes can be found in the [AD9694 data sheet](https://www.analog.com/media/en/technical-documentation/data-sheets/ad9694.pdf), Table 27. We offer support for only a few of them.

If other configurations are desired, then the parameters from the HDL project (see below) need to be changed, as well as the Linux/no-OS project configurations.

:warning: To have multichip synchronization, we will be treating the two links as one, thus L and M parameters are doubled!

This project uses the 8b10b link layer defined in JESD204B.

### Overridable parameters

| Key | Default | Values and description |
| --- | --- | --- |
| RX_JESD_M | 4 | RX number of converters |
| RX_JESD_L | 4 | RX number of lanes |
| RX_JESD_S | 1 | RX number of samples per converter per frame |

### Example configurations

#### [DEFAULT] Default configuration

This specific command is equivalent to running `make` only:

```
make RX_JESD_M=4 \
RX_JESD_L=4 \
RX_JESD_S=1
```

Corresponding device tree: [zynqmp-zcu102-rev10-ad9694.dts](https://github.com/analogdevicesinc/linux/blob/main/arch/arm64/boot/dts/xilinx/zynqmp-zcu102-rev10-ad9694.dts)
