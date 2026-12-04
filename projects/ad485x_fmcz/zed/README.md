<!-- no_no_os, no_dts -->

# AD485X-FMCZ/ZED HDL Project

- VADJ with which it was tested in hardware: 2.5V

## Building the project

The parameters configurable through the `make` command, can be found below, as well as in the **system_project.tcl** file; it contains the default configuration.

```
cd projects/ad485x/zed
make
```

### Overridable parameters

| Key | Default | Values and description |
| --- | --- | --- |
| LVDS_CMOS_N | 0 | Interface type: `0` = CMOS, `1` = LVDS |
| THREE_W_SPI | 0 | SPI configuration: `0` = 4-wire SPI, `1` = 3-wire SPI |
| DEVICE | AD4858 | Target device: `AD4851`, `AD4852`, `AD4853`, `AD4854`, `AD4855`, `AD4856`, `AD4857`, `AD4858` |

### Example configurations

#### [DEFAULT] Configuration using CMOS interface, 4 wire SPI

Connect the evaluation board FMC to the FMC connector of Zedboard.

This specific command is equivalent to running "make" only:

```
make LVDS_CMOS_N=0 THREE_W_SPI=0
```

#### Configurations using LVDS interface

To build the LVDS interface - 4 wire SPI:

```
make LVDS_CMOS_N=1 THREE_W_SPI=0
```

To build the LVDS interface - 3 wire SPI:

```
make LVDS_CMOS_N=1 THREE_W_SPI=1
```

#### Configurations using LVDS interface

To build a specific part configuration:

```
make DEVICE=AD4851
```
