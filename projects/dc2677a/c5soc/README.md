<!-- no_no_os -->

# DC2677A/C5SOC HDL Project

- VADJ with which it was tested in hardware:
  - 2.5V - LVDS
  - 3.3V - CMOS

## Building the project

The parameters configurable through the `make` command, can be found below, as well as in the **system_project.tcl** file; it contains the default configuration.

```
cd projects/dc2677a/c5soc
make
```

### Overridable parameters

| Key | Default | Values and description |
| --- | --- | --- |
| LVDS_CMOS_N | 0 | Data and clock signal type: `0` = single-ended (CMOS), `1` = differential (LVDS) |
| LTC235X_FAMILY | 0 | Device variant: `0` = LTC2358-18, `1` = LTC2358-16 |

### Example configurations

#### [DEFAULT] Configuration using CMOS interface

This specific command is equivalent to running "make" only:

```
make LVDS_CMOS_N=0 LTC235X_FAMILY=0
```

Corresponding device tree: [socfpga_cyclone5_sockit_dc2677a.dts](https://github.com/analogdevicesinc/linux/blob/main/arch/arm/boot/dts/intel/socfpga/socfpga_cyclone5_sockit_dc2677a.dts)

#### Configuration using CMOS interface and LTC2358-16

```
make LVDS_CMOS_N=0 LTC235X_FAMILY=1
```
