<!-- no_no_os -->

# ADAQ23875/ZED HDL Project

- VADJ with which it was tested in hardware: 2.5V

## Building the project

The parameters configurable through the ``make`` command, can be found below, as well as in the **system_project.tcl** file; it contains the default configuration.

```
cd projects/adaq23875/zed
make
```

### Overridable parameters

| Key | Default | Values and description |
| --- | --- | --- |
| TWOLANES | 1 | Lane mode: `1` = two-lane, `0` = one-lane |
| ADC_RES | 18 | ADC input data resolution [bits]: `18`, `16` |

### Example configurations

#### [DEFAULT] Two lanes, 18-bit resolution

This specific command is equivalent to running `make` only:

```
make TWOLANES=1 \
ADC_RES=18
```

Corresponding device tree: [zynq-zed-adv7511-adaq23878.dts](https://github.com/analogdevicesinc/linux/blob/add_adaq2387x_support/arch/arm/boot/dts/xilinx/zynq-zed-adv7511-adaq23878.dts)

#### One lane, 18-bit resolution

```
make TWOLANES=0 \
ADC_RES=18
```

#### Two lanes, 16-bit resolution

```
make TWOLANES=1 \
ADC_RES=16
```

Corresponding device tree: [zynq-zed-adv7511-adaq23875.dts](https://github.com/analogdevicesinc/linux/blob/add_adaq2387x_support/arch/arm/boot/dts/xilinx/zynq-zed-adv7511-adaq23875.dts)

#### One lane, 16-bit resolution

```
make TWOLANES=0 \
ADC_RES=16
```
