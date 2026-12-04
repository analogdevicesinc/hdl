<!-- no_no_os -->

# DAC-FMC-EBZ/ZC706 HDL Project

- VADJ with which it was tested in hardware: 2.5V

## Building the project

The parameters configurable through the `make` command, can be found below, as well as in the **common/config.tcl** file; it contains the default configuration.

```
cd projects/dac_fmc_ebz/zc706
make
```

If other configurations are desired, then the parameters from the HDL project (see below) need to be changed, as well as the Linux/no-OS project configurations.

### Overridable parameters

| Key | Default | Values and description |
| --- | --- | --- |
| ADI_DAC_DEVICE | AD9172 | Desired device (currently supported: AD9144, AD9154, AD917x) |
| ADI_DAC_MODE | 04 | Configuration mode of JESD parameters supported by the device (check **common/config.tcl**) |
| M | 4 | TX number of converters per link (derived from `ADI_DAC_DEVICE`/`ADI_DAC_MODE` if not set) |
| L | 4 | TX number of lanes per link (derived from `ADI_DAC_DEVICE`/`ADI_DAC_MODE` if not set) |
| S | 1 | TX number of samples per converter per frame (derived from `ADI_DAC_DEVICE`/`ADI_DAC_MODE` if not set) |
| NP | 16 | TX number of bits per sample, only 16 is supported |

### Example configurations

#### [DEFAULT] ADI_DAC_DEVICE=AD9172, ADI_DAC_MODE=04

This specific command is equivalent to running `make` only:

```
make ADI_DAC_DEVICE=AD9172 ADI_DAC_MODE=04
```

Corresponding device tree: [zynq-zc706-adv7511-ad9172-fmc-ebz.dts](https://github.com/analogdevicesinc/linux/blob/main/arch/arm/boot/dts/xilinx/zynq-zc706-adv7511-ad9172-fmc-ebz.dts)

#### ADI_DAC_DEVICE=AD9136, ADI_DAC_MODE=11

```
make ADI_DAC_DEVICE=AD9136 ADI_DAC_MODE=11
```

Corresponding device tree: [zynq-zc706-adv7511-ad9136-fmc-ebz.dts](https://github.com/analogdevicesinc/linux/blob/main/arch/arm/boot/dts/xilinx/zynq-zc706-adv7511-ad9136-fmc-ebz.dts)
