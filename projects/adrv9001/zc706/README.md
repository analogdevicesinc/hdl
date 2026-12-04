<!-- no_no_os -->

# ADRV9001/ZC706 HDL Project

- VADJ with which it was tested in hardware: 1.8V

## Building the project

The parameter configurable through the `make` command, can be found below, as well as in the **system_project.tcl** file; it contains the default configuration.

```
cd projects/adrv9001/zc706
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

Corresponding device tree: [zynq-zc706-adv7511-adrv9002.dts](https://github.com/analogdevicesinc/linux/blob/main/arch/arm/boot/dts/xilinx/zynq-zc706-adv7511-adrv9002.dts)
