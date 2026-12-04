# AD738X-FMC/ZED HDL Project

- VADJ with which it was tested in hardware: 2.5V

## Building the project

The parameters configurable through the `make` command, can be found below, as well as in the **system_project.tcl** file; it contains the default configuration.

```
cd projects/ad738x_fmc/zed
make
```

For the ALERT functionality, the following parameter will be used in `make` command: ALERT_SPI_N.
For the serial data output functionality, the following parameters will be used in `make` command: ALERT_SPI_N, NUM_OF_SDIO.

### Overridable parameters

| Key | Default | Values and description |
| --- | --- | --- |
| ALERT_SPI_N | 0 | ALERT_SPI_N pin function: `0` = serial data output (SDOB-SDOD), `1` = ALERT |
| NUM_OF_SDIO | 1 | Number of SDI lines: `1`, `2`, `4` |

### Example configurations

#### [DEFAULT] Default configuration

This specific command is equivalent to running `make` only:

```
cd projects/ad738x_fmc/zed
make ALERT_SPI_N=0 NUM_OF_SDIO=1
```

Corresponding device tree: [zynq-zed-adv7511-ad7380.dts](https://github.com/analogdevicesinc/linux/blob/main/arch/arm/boot/dts/xilinx/zynq-zed-adv7511-ad7380.dts)

Corresponding No-OS project: [ad738x_fmcz](https://github.com/analogdevicesinc/no-OS/tree/main/projects/ad738x_fmcz)
