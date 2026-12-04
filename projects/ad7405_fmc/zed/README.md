<!-- no_no_os -->

# AD7405-FMC/ZED HDL Project

- VADJ with which it was tested in hardware: 2.5V

## Building the project

The parameter configurable through the `make` command, can be found below, as well as in the **system_project.tcl** file; it contains the default configuration.

```
cd projects/ad7405_fmc/zed
make
```

### Overridable parameters

| Key | Default | Values and description |
| --- | --- | --- |
| LVDS_CMOS_N | 0 | Data and clock signal type: `0` = single-ended (CMOS), `1` = differential (LVDS) |

### Example configurations

#### [DEFAULT] Configuration using CMOS interface

This specific command is equivalent to running "make" only:

```
make LVDS_CMOS_N=0
```

Corresponding device trees:

- [zynq-zed-adum7701.dts](https://github.com/analogdevicesinc/linux/blob/main/arch/arm/boot/dts/xilinx/zynq-zed-adum7701.dts)
- [zynq-zed-adum7801.dts](https://github.com/analogdevicesinc/linux/blob/main/arch/arm/boot/dts/xilinx/zynq-zed-adum7801.dts)
- [zynq-zed-adum7802.dts](https://github.com/analogdevicesinc/linux/blob/main/arch/arm/boot/dts/xilinx/zynq-zed-adum7802.dts)
- [zynq-zed-adum7811.dts](https://github.com/analogdevicesinc/linux/blob/main/arch/arm/boot/dts/xilinx/zynq-zed-adum7811.dts)
- [zynq-zed-adum7812.dts](https://github.com/analogdevicesinc/linux/blob/main/arch/arm/boot/dts/xilinx/zynq-zed-adum7812.dts)

#### Configuration using LVDS interface

```
make LVDS_CMOS_N=1
```

Corresponding device tree: [zynq-zed-ad7405.dts](https://github.com/analogdevicesinc/linux/blob/main/arch/arm/boot/dts/xilinx/zynq-zed-ad7405.dts)
