<!-- no_no_os -->

# AD4080-FMC-EVB/ZED HDL Project

- VADJ with which it was tested in hardware: 2.5V

## Building the project

The parameters configurable through the `make` command, can be found below, as well as in the **system_project.tcl** file; it contains the default configuration.

```
cd projects/ad4080_fmc_evb/zed
make
```

### Overridable parameters

| Key | Default | Values and description |
| --- | --- | --- |
| ADC_N_BITS | 20 | Maximum ADC sample data width: `20` = 32-bit data bus (required for AD4080), `16` / `14` = 16-bit data bus |
| SPI_SLAVE | 0 | SPI slave interface on PMOD JB (pmod_spi_cs, pmod_spi_sclk, pmod_spi_miso, pmod_data_ready): `0` = not included, `1` = included |

### Example configurations

#### [DEFAULT] Default configuration

This specific command is equivalent to running `make` only:

```
cd projects/ad4080_fmc_evb/zed
make ADC_N_BITS=20 SPI_SLAVE=0
```

Corresponding device tree: [zynq-zed-ad4080.dts](https://github.com/analogdevicesinc/linux/blob/main/arch/arm/boot/dts/xilinx/zynq-zed-ad4080.dts)

#### SPI slave interface enabled

```
make ADC_N_BITS=20 SPI_SLAVE=1
```
