# ADRV9001/ZCU102 HDL Project

- VADJ with which it was tested in hardware: 1.8V

## Building the project

The parameter configurable through the `make` command, can be found below, as well as in the **system_project.tcl** file; it contains the default configuration.

```
cd projects/adrv9001/zcu102
make
```

### Overridable parameters

| Key | Default | Values and description |
| --- | --- | --- |
| CMOS_LVDS_N | 1 | Type of the data and clock signals: `0` = differential (LVDS), `1` = single-ended (CMOS) |

### Example configurations

#### [DEFAULT] Configuration using CMOS interface

This specific command is equivalent to running "make" only:

```
make CMOS_LVDS_N=1
```

Corresponding device tree: [zynqmp-zcu102-rev10-adrv9002.dts](https://github.com/analogdevicesinc/linux/blob/main/arch/arm64/boot/dts/xilinx/zynqmp-zcu102-rev10-adrv9002.dts)

Corresponding No-OS project: [adrv9001](https://github.com/analogdevicesinc/no-OS/tree/main/projects/adrv9001)
